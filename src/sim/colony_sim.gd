class_name ColonySim
extends RefCounted
## The whole colony simulation. No objects per ant: every property is a packed array.
##
## One tick is 1/60 s. Every tick a quarter of the ants think and move (ant index modulo
## PHASES), so the work is spread evenly and an ant acts 15 times per second. An ant
## evaluates the rules of its caste top to bottom and performs the first that matches.
##
## The loop in _update_ants is written flat on purpose (no calls, local copies of the
## arrays): it is the hot path that has to carry 2000 ants. Its random numbers come from
## an inline generator that is seeded from SimRng, so a run still replays from its seed.

enum Outcome { RUNNING, WON, LOST }
enum LoseReason { NONE, TIME, EXTINCT, LOSSES }

const TICKS_PER_SECOND: int = 60
const PHASES: int = 4
const SPEED: float = 0.3
const WANDER_TURN: float = 0.9
const SENSE_DISTANCE: float = 2.2
const SENSE_COS: float = 0.8253
const SENSE_SIN: float = 0.5646
const FOLLOW_TURN: float = 0.5
const SMELL_THRESHOLD: float = 0.03
const DEPOSIT: float = 1.0
const FIELD_CAP: float = 10.0
const CHARGE_DECAY: float = 0.99
const GRAB_REACH_SQUARED: float = 0.8
const SEE_ENEMY_SQUARED: float = 36.0
const BITE_REACH_SQUARED: float = 2.6
const ATTACK_REACH_SQUARED: float = 2.0
const MAX_HP: PackedInt32Array = [2, 14]
const DAMAGE: PackedInt32Array = [1, 3]
const MEALS_PER_FOOD: int = 6
const HUNGRY_BELOW: float = 0.35
const EAT_BELOW: float = 0.55
const NO_RULE: int = 255
const HIT_STRIDE: int = RuleSet.MAX_RULES + 1
const RANDOM_SCALE: float = 1.0 / 2147483648.0
const MAX_EVENTS: int = 300
const ENEMY_EVERY_TICKS: int = 4
const OUTCOME_EVERY_TICKS: int = 20
const STORM_WARNING_SECONDS: int = 7

const EVENT_DELIVER: int = 1
const EVENT_PICKUP: int = 2
const EVENT_ANT_DIED: int = 3
const EVENT_ENEMY_DIED: int = 4
const EVENT_HATCH: int = 5
const EVENT_STOLEN: int = 6
const EVENT_FLOOD: int = 7
const EVENT_ENEMY_ARRIVED: int = 8

var def: ScenarioDef
var map: WorldMap
var field: PheromoneField
var enemies: EnemySwarm
var rules: RuleSet

var tick: int = 0
var outcome: Outcome = Outcome.RUNNING
var lose_reason: LoseReason = LoseReason.NONE
var stock: int = 0
var delivered: int = 0
var deaths: int = 0
var kills: int = 0
var stolen: int = 0
var hatched: int = 0
var alive_count: int = 0
## True from the warning before a flood until the water is gone again.
var storm: bool = false
var spawn_per_tick: int = 1

## Ant slots in use (dead ants keep their slot until it is reused).
var count: int = 0
var capacity: int = 0
var x: PackedFloat32Array = PackedFloat32Array()
var y: PackedFloat32Array = PackedFloat32Array()
var previous_x: PackedFloat32Array = PackedFloat32Array()
var previous_y: PackedFloat32Array = PackedFloat32Array()
var heading: PackedFloat32Array = PackedFloat32Array()
var carrying: PackedByteArray = PackedByteArray()
var caste: PackedByteArray = PackedByteArray()
var alive: PackedByteArray = PackedByteArray()
var hp: PackedByteArray = PackedByteArray()
var energy: PackedFloat32Array = PackedFloat32Array()
var charge: PackedFloat32Array = PackedFloat32Array()
## Rule each ant performed in its last update, NO_RULE when none matched.
var rule_of: PackedByteArray = PackedByteArray()
## How often each rule ran since the view last took the numbers:
## [caste * HIT_STRIDE + rule], the last entry of a caste counts "no rule matched".
var rule_hits: PackedInt32Array = PackedInt32Array()
## Things that happened, for sounds and effects: flat [kind, x, y] groups.
var events: PackedFloat32Array = PackedFloat32Array()

var _queued: PackedInt32Array = [0, 0]
var _free: PackedInt32Array = PackedInt32Array()
var _random: int = 1
var _brood_progress: int = 0
var _rng: SimRng
var _meals: int = 0


func _init(scenario: ScenarioDef, rule_set: RuleSet, seed_override: int = -1) -> void:
	def = scenario
	rules = rule_set
	var seed_value: int = scenario.seed_value if seed_override < 0 else seed_override
	var rng: SimRng = SimRng.new(seed_value)
	_rng = rng
	map = WorldMap.build(scenario, rng)
	field = PheromoneField.new(WorldMap.W, WorldMap.H)
	enemies = EnemySwarm.new(scenario.enemies, rng.next_int())
	_random = (rng.next_int() & 0x7fffffff) | 1
	stock = scenario.start_stock
	capacity = maxi(scenario.max_ants, scenario.workers + scenario.soldiers)
	for list: PackedFloat32Array in [x, y, previous_x, previous_y, heading, energy, charge]:
		list.resize(capacity)
	for list: PackedByteArray in [carrying, caste, alive, hp, rule_of]:
		list.resize(capacity)
	rule_hits.resize(RuleSet.CASTES * HIT_STRIDE)
	_queued[RuleSet.WORKER] = scenario.workers
	_queued[RuleSet.SOLDIER] = scenario.soldiers


func seconds() -> float:
	return float(tick) / float(TICKS_PER_SECOND)


## Ants that are alive or still waiting to leave the nest.
func colony_size() -> int:
	return alive_count + _queued[0] + _queued[1]


func food_goal_progress() -> float:
	if def.goal_food <= 0:
		return 1.0
	return clampf(float(stock) / float(def.goal_food), 0.0, 1.0)


## Seconds until the next flood starts, -1 when it never rains or it is raining now.
func seconds_to_flood() -> int:
	if def.flood_period <= 0 or map.flooded:
		return -1
	var period: int = def.flood_period * TICKS_PER_SECOND
	var start: int = (def.flood_period - def.flood_duration) * TICKS_PER_SECOND
	@warning_ignore("integer_division")
	return maxi((start - tick % period) / TICKS_PER_SECOND, 0)


## Index of the living ant closest to a point, -1 when none is within reach.
func nearest_ant(at_x: float, at_y: float, reach: float) -> int:
	var best: int = -1
	var best_gap: float = reach * reach
	for index: int in count:
		if alive[index] == 0:
			continue
		var dx: float = x[index] - at_x
		var dy: float = y[index] - at_y
		var gap: float = dx * dx + dy * dy
		if gap < best_gap:
			best_gap = gap
			best = index
	return best


## Returns the rule counters and starts counting from zero again.
func take_rule_hits() -> PackedInt32Array:
	var result: PackedInt32Array = rule_hits.duplicate()
	rule_hits.fill(0)
	return result


func take_events() -> PackedFloat32Array:
	var result: PackedFloat32Array = events
	events = PackedFloat32Array()
	return result


## Number that changes when anything about the run differs. For determinism tests.
func state_hash() -> int:
	var parts: Array = [tick, stock, delivered, deaths, kills, alive_count, _random]
	parts.append(x.to_byte_array())
	parts.append(y.to_byte_array())
	parts.append(carrying)
	parts.append(field.data.to_byte_array())
	parts.append(enemies.x.to_byte_array())
	return hash(parts)


## Adds an ant right now (sandbox button, tests). Returns its index or -1 when full.
func spawn_ant(ant_caste: int, at_x: float, at_y: float) -> int:
	var index: int = -1
	if not _free.is_empty():
		index = _free[_free.size() - 1]
		_free.remove_at(_free.size() - 1)
	elif count < capacity:
		index = count
		count += 1
	if index < 0:
		return -1
	x[index] = at_x
	y[index] = at_y
	previous_x[index] = at_x
	previous_y[index] = at_y
	heading[index] = _next_random() * TAU
	carrying[index] = 0
	caste[index] = ant_caste
	alive[index] = 1
	hp[index] = MAX_HP[ant_caste]
	energy[index] = 1.0
	charge[index] = 1.0
	rule_of[index] = NO_RULE
	alive_count += 1
	return index


## Queues more ants to walk out of the nest.
func queue_ants(ant_caste: int, amount: int) -> void:
	_queued[ant_caste] += maxi(amount, 0)


func step() -> void:
	if outcome != Outcome.RUNNING:
		return
	tick += 1
	_hatch_queued()
	_update_weather()
	field.step(map.blocked)
	_update_ants(tick % PHASES)
	if tick % ENEMY_EVERY_TICKS == 0:
		_update_enemies()
	if tick % OUTCOME_EVERY_TICKS == 0:
		_check_outcome()
	if def.regrow_seconds > 0 and tick % (def.regrow_seconds * TICKS_PER_SECOND) == 0:
		_regrow()


func _next_random() -> float:
	_random = (_random * 1103515245 + 12345) & 0x7fffffff
	return float(_random) * RANDOM_SCALE


func _add_event(kind: int, at_x: float, at_y: float) -> void:
	if events.size() < MAX_EVENTS:
		events.append(float(kind))
		events.append(at_x)
		events.append(at_y)


func _hatch_queued() -> void:
	for step_index: int in spawn_per_tick:
		var ant_caste: int = RuleSet.WORKER
		if _queued[RuleSet.WORKER] <= 0 or (step_index % 4 == 3 and _queued[RuleSet.SOLDIER] > 0):
			ant_caste = RuleSet.SOLDIER
		if _queued[ant_caste] <= 0:
			return
		var at_x: float = float(map.nest.x) + 0.5 + (_next_random() - 0.5) * 2.0
		var at_y: float = float(map.nest.y) + 0.5 + (_next_random() - 0.5) * 2.0
		if spawn_ant(ant_caste, at_x, at_y) < 0:
			_queued[ant_caste] = 0
			return
		_queued[ant_caste] -= 1


func _update_weather() -> void:
	if def.flood_period <= 0:
		return
	var period: int = def.flood_period * TICKS_PER_SECOND
	var start: int = (def.flood_period - def.flood_duration) * TICKS_PER_SECOND
	var at: int = tick % period
	storm = at >= start - STORM_WARNING_SECONDS * TICKS_PER_SECOND
	map.set_storm(storm)
	if not map.set_flooded(at >= start):
		return
	if not map.flooded:
		return
	_add_event(EVENT_FLOOD, float(map.nest.x), float(map.nest.y))
	field.clear_where(map.terrain, WorldMap.FLOODPLAIN)
	for index: int in count:
		if alive[index] == 0:
			continue
		if map.blocked[int(y[index]) * WorldMap.W + int(x[index])] != 0:
			_kill_ant(index)


func _kill_ant(index: int) -> void:
	alive[index] = 0
	alive_count -= 1
	deaths += 1
	_free.append(index)
	_add_event(EVENT_ANT_DIED, x[index], y[index])


func _deliver(at_x: float, at_y: float) -> void:
	stock += 1
	delivered += 1
	_add_event(EVENT_DELIVER, at_x, at_y)
	if def.brood_cost <= 0:
		return
	_brood_progress += 1
	if _brood_progress >= def.brood_cost and colony_size() < def.max_ants:
		_brood_progress = 0
		hatched += 1
		_queued[RuleSet.WORKER] += 1
		_add_event(EVENT_HATCH, float(map.nest.x), float(map.nest.y))


func _update_enemies() -> void:
	var before: int = enemies.count
	var taken: int = enemies.step(tick, map, stock)
	if enemies.count > before:
		var last: int = enemies.count - 1
		_add_event(EVENT_ENEMY_ARRIVED, enemies.x[last], enemies.y[last])
	if taken > 0:
		stock -= taken
		stolen += taken
		_add_event(EVENT_STOLEN, float(map.nest.x), float(map.nest.y))


## Sandbox: a new food pile appears somewhere on open ground.
func _regrow() -> void:
	for attempt: int in 12:
		var at_x: int = _rng.range_int(WorldMap.BORDER + 3, WorldMap.W - WorldMap.BORDER - 4)
		var at_y: int = _rng.range_int(WorldMap.BORDER + 3, WorldMap.H - WorldMap.BORDER - 4)
		if map.terrain[at_y * WorldMap.W + at_x] != WorldMap.OPEN:
			continue
		map.add_pile(Vector3i(at_x, at_y, 2), def.food_per_cell)
		map.finish_food()
		return


func _check_outcome() -> void:
	var food_done: bool = def.goal_food <= 0 or stock >= def.goal_food
	var kills_done: bool = def.goal_kills <= 0 or kills >= def.goal_kills
	if (def.goal_food > 0 or def.goal_kills > 0) and food_done and kills_done:
		outcome = Outcome.WON
	elif def.max_deaths > 0 and deaths > def.max_deaths:
		lose_reason = LoseReason.LOSSES
	elif def.time_limit > 0 and tick >= def.time_limit * TICKS_PER_SECOND:
		lose_reason = LoseReason.TIME
	elif colony_size() <= 0:
		lose_reason = LoseReason.EXTINCT
	if lose_reason != LoseReason.NONE:
		outcome = Outcome.LOST


func _update_ants(phase: int) -> void:
	var w: int = WorldMap.W
	var scents: PackedFloat32Array = field.data
	var blocked: PackedByteArray = map.blocked
	var terrain: PackedByteArray = map.terrain
	var food_near: PackedInt32Array = map.food_near
	var home_angle: PackedFloat32Array = map.home_angle
	var home_dist: PackedInt32Array = map.home_dist
	var cards: PackedInt32Array = rules.data
	var smell_min: float = SMELL_THRESHOLD / field.scale
	var deposit: float = DEPOSIT / field.scale
	var cap: float = FIELD_CAP / field.scale
	var has_enemies: bool = enemies.alive_count > 0
	var enemy_grid: PackedInt32Array = enemies.grid
	var enemy_x: PackedFloat32Array = enemies.x
	var enemy_y: PackedFloat32Array = enemies.y
	var hunger: bool = def.hunger
	var hunger_step: float = 1.0 / float(maxi(def.energy_seconds, 1) * 15)
	var stock_low: bool = stock < def.stock_low_limit
	var mood_tick: int = tick >> 8
	var rain: bool = storm
	var random: int = _random
	for i: int in range(phase, count, PHASES):
		if alive[i] == 0:
			continue
		var ax: float = x[i]
		var ay: float = y[i]
		var angle: float = heading[i]
		var cell: int = int(ay) * w + int(ax)
		var load: int = carrying[i]
		var kind: int = caste[i]
		var roll: float = 0.0

		var enemy: int = -1
		var enemy_dx: float = 0.0
		var enemy_dy: float = 0.0
		var enemy_gap: float = 1000000.0
		if has_enemies:
			var slot: int = enemy_grid[(int(ay) >> 2) * 24 + (int(ax) >> 2)]
			if slot > 0:
				enemy = slot - 1
				enemy_dx = enemy_x[enemy] - ax
				enemy_dy = enemy_y[enemy] - ay
				enemy_gap = enemy_dx * enemy_dx + enemy_dy * enemy_dy
				if enemy_gap < BITE_REACH_SQUARED:
					random = (random * 1103515245 + 12345) & 0x7fffffff
					if float(random) * RANDOM_SCALE < EnemySwarm.BITE_CHANCE[enemies.kind[enemy]]:
						if hp[i] <= 1:
							_kill_ant(i)
							continue
						hp[i] -= 1

		var fuel: float = 1.0
		if hunger:
			fuel = energy[i] - hunger_step
			if fuel < EAT_BELOW and stock > 0 and home_dist[cell] <= 2:
				fuel = 1.0
				_meals += 1
				if _meals >= MEALS_PER_FOOD:
					_meals = 0
					stock -= 1
			if fuel <= 0.0:
				_kill_ant(i)
				continue
			energy[i] = fuel

		var action: int = 0
		var marker: int = 0
		var chosen: int = NO_RULE
		var base: int = kind * 24
		for rule: int in 6:
			var at: int = base + rule * 4
			var rule_action: int = cards[at + 2]
			if rule_action == 0:
				continue
			var holds: bool = true
			for which: int in 2:
				var card: int = cards[at + which]
				if card == 0:
					continue
				if card == 1:
					holds = load == 1
				elif card == 2:
					holds = load == 0
				elif card == 3:
					holds = food_near[cell] >= 0
				elif card == 4:
					holds = home_dist[cell] <= 2
				elif card <= 7:
					holds = scents[cell * 3 + card - 5] > smell_min
				elif card == 8:
					holds = enemy_gap < SEE_ENEMY_SQUARED
				elif card == 9:
					holds = hunger and fuel < HUNGRY_BELOW
				elif card == 10:
					holds = ((i * 7919 + (mood_tick + i) * 104729) & 1023) < 256
				elif card == 11:
					holds = stock_low
				else:
					holds = rain
				if not holds:
					break
			if holds:
				action = rule_action
				marker = cards[at + 3]
				chosen = rule
				break

		var moves: bool = true
		var wary: bool = false
		if action == 20:
			random = (random * 1103515245 + 12345) & 0x7fffffff
			angle += (float(random) * RANDOM_SCALE - 0.5) * WANDER_TURN
		elif action == 23:
			random = (random * 1103515245 + 12345) & 0x7fffffff
			angle = home_angle[cell] + (float(random) * RANDOM_SCALE - 0.5) * 0.5
			# An ant on its way home never steps onto ground that is about to flood.
			wary = rain
		elif action >= 24 and action <= 26:
			var channel: int = action - 24
			var ahead_x: float = cos(angle) * SENSE_DISTANCE
			var ahead_y: float = sin(angle) * SENSE_DISTANCE
			var front: float = scents[(int(ay + ahead_y) * w + int(ax + ahead_x)) * 3 + channel]
			var side_x: float = ahead_x * SENSE_COS + ahead_y * SENSE_SIN
			var side_y: float = ahead_y * SENSE_COS - ahead_x * SENSE_SIN
			var left: float = scents[(int(ay + side_y) * w + int(ax + side_x)) * 3 + channel]
			side_x = ahead_x * SENSE_COS - ahead_y * SENSE_SIN
			side_y = ahead_y * SENSE_COS + ahead_x * SENSE_SIN
			var right: float = scents[(int(ay + side_y) * w + int(ax + side_x)) * 3 + channel]
			random = (random * 1103515245 + 12345) & 0x7fffffff
			roll = float(random) * RANDOM_SCALE - 0.5
			if front >= left and front >= right:
				angle += roll * (0.25 if front > smell_min else WANDER_TURN)
			elif left > right:
				angle -= FOLLOW_TURN + roll * 0.2
			else:
				angle += FOLLOW_TURN + roll * 0.2
		elif action == 21:
			var target: int = food_near[cell]
			if load != 0 or target < 0:
				random = (random * 1103515245 + 12345) & 0x7fffffff
				angle += (float(random) * RANDOM_SCALE - 0.5) * WANDER_TURN
			else:
				@warning_ignore("integer_division")
				var food_dy: float = float(target / w) + 0.5 - ay
				var food_dx: float = float(target % w) + 0.5 - ax
				if food_dx * food_dx + food_dy * food_dy < GRAB_REACH_SQUARED:
					if map.take_food(target):
						load = 1
						carrying[i] = 1
						angle += PI
						moves = false
						_add_event(EVENT_PICKUP, ax, ay)
				else:
					angle = atan2(food_dy, food_dx)
		elif action == 22:
			moves = false
			if load != 0:
				load = 0
				carrying[i] = 0
				angle += PI
				if home_dist[cell] <= 2:
					_deliver(ax, ay)
				else:
					map.add_food(cell)
		elif action == 27:
			if enemy_gap < ATTACK_REACH_SQUARED:
				moves = false
				angle = atan2(enemy_dy, enemy_dx)
				if enemies.hit(enemy, DAMAGE[kind]):
					kills += 1
					_add_event(EVENT_ENEMY_DIED, enemy_x[enemy], enemy_y[enemy])
					has_enemies = enemies.alive_count > 0
			elif enemy_gap < SEE_ENEMY_SQUARED:
				angle = atan2(enemy_dy, enemy_dx)
			else:
				random = (random * 1103515245 + 12345) & 0x7fffffff
				angle += (float(random) * RANDOM_SCALE - 0.5) * WANDER_TURN
		elif action == 28:
			random = (random * 1103515245 + 12345) & 0x7fffffff
			roll = float(random) * RANDOM_SCALE - 0.5
			if enemy_gap < SEE_ENEMY_SQUARED:
				angle = atan2(-enemy_dy, -enemy_dx) + roll
			else:
				angle += roll * WANDER_TURN
		else:
			moves = false

		previous_x[i] = ax
		previous_y[i] = ay
		if moves:
			var next_x: float = ax + cos(angle) * SPEED
			var next_y: float = ay + sin(angle) * SPEED
			var next_cell: int = int(next_y) * w + int(next_x)
			if blocked[next_cell] != 0 or (wary and terrain[next_cell] == 2 and terrain[cell] == 0):
				random = (random * 1103515245 + 12345) & 0x7fffffff
				angle += PI * 0.5 + float(random) * RANDOM_SCALE * PI
			else:
				x[i] = next_x
				y[i] = next_y
				cell = next_cell
		heading[i] = angle

		# A fresh streak of the same rule starts with a strong scent that then fades, so a
		# trail is strongest where the ant began laying it. The scent goes where the ant
		# now stands, so an ant that reacts to a scent by laying it keeps smelling it.
		var scent: float = charge[i] if chosen == rule_of[i] else 1.0
		if marker != 0 and home_dist[cell] > 2:
			var index: int = cell * 3 + marker - 40
			var stored: float = scents[index] + deposit * scent
			scents[index] = stored if stored < cap else cap
		charge[i] = scent * CHARGE_DECAY
		rule_of[i] = chosen
		rule_hits[kind * 7 + (chosen if chosen < 6 else 6)] += 1
	_random = random
