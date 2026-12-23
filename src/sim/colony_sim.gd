class_name ColonySim
extends RefCounted
## The whole colony simulation. No objects per ant: every property is a packed array.
##
## One tick is 1/60 s. Every tick a quarter of the ants think and move (ant index modulo
## PHASES), so the work is spread evenly and an ant acts 15 times per second. An ant
## evaluates the rules of its caste top to bottom and performs the first that matches.
##
## The ant updates live in AntLoop, the hot path that has to carry 2000 ants. Its random
## numbers come from an inline generator that is seeded from SimRng (random_state), so a run
## still replays from its seed.
##
## A ColonySim may be stepped on a worker thread (see SimRunner). Nothing here touches the
## engine, so the result is the same on every thread.

enum Outcome { RUNNING, WON, LOST }
enum LoseReason { NONE, TIME, EXTINCT, LOSSES }
enum DeathCause { BITTEN, STARVED, DROWNED, FROZEN }

const TICKS_PER_SECOND: int = 60
const PHASES: int = 4
const MAX_HP: PackedInt32Array = [2, 14]
const MEALS_PER_FOOD: int = 6
const NO_RULE: int = AntLoop.NO_RULE
const HIT_STRIDE: int = RuleSet.MAX_RULES + 1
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
const EVENT_DUG: int = 9
const EVENT_BRIDGE: int = 10
const EVENT_FROST: int = 11
const EVENT_SPOILED: int = 12
## Stock a delivered toadstool spoils.
const SPOILS: int = 4
const SCENT_EVERY_TICKS: int = 6
## How steeply a smell of the land falls off. A flat one would let ants circle around it.
const SCENT_SLOPE: float = 5.0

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
## Deaths by DeathCause.
var deaths_by: PackedInt32Array = [0, 0, 0, 0]
## Dead ants by the rule they followed: HIT_STRIDE numbers for every caste.
var deaths_under: PackedInt32Array = PackedInt32Array()
## Ants that lie in a bridge. They live, but they never walk again.
var bridged: int = 0
## Food picked up, and food put down again outside the nest.
var picked: int = 0
var dropped: int = 0
var kills: int = 0
## Toadstools carried into the nest.
var spoiled: int = 0
var stolen: int = 0
var hatched: int = 0
var alive_count: int = 0
## True from the warning before a flood until the water is gone again.
var storm: bool = false
## True while a cold snap kills ants outside.
var freezing: bool = false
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
## 1 while the load of the ant is a toadstool.
var tainted: PackedByteArray = PackedByteArray()
var caste: PackedByteArray = PackedByteArray()
var alive: PackedByteArray = PackedByteArray()
var hp: PackedByteArray = PackedByteArray()
## True once any ant was hurt. Until then the loop does not look for wounds.
var wounds: bool = false
var energy: PackedFloat32Array = PackedFloat32Array()
var charge: PackedFloat32Array = PackedFloat32Array()
## 0..1 for every ant: how far out on the right side of a trail it likes to walk.
var lane: PackedFloat32Array = PackedFloat32Array()
## Living ants in every cell of the map.
var crowd: PackedInt32Array = PackedInt32Array()
## Rule each ant performed in its last update, NO_RULE when none matched.
var rule_of: PackedByteArray = PackedByteArray()
## How often each rule ran since the view last took the numbers:
## [caste * HIT_STRIDE + rule], the last entry of a caste counts "no rule matched".
var rule_hits: PackedInt32Array = PackedInt32Array()
## State of the inline generator of the ant loop.
var random_state: int = 1
## Things that happened, for sounds and effects: flat [kind, x, y] groups.
var events: PackedFloat32Array = PackedFloat32Array()

var _queued: PackedInt32Array = [0, 0]
var _free: PackedInt32Array = PackedInt32Array()
var _brood_progress: int = 0
var _rng: SimRng
var _meals: int = 0
var _loop: AntLoop = AntLoop.new()
## Where the smells of the land come from: index into the scent field and strength.
var _source_at: PackedInt32Array = PackedInt32Array()
var _source_strength: PackedFloat32Array = PackedFloat32Array()
## Rule counters that take_rule_hits() already handed out.
var _hits_taken: PackedInt32Array = PackedInt32Array()


func _init(scenario: ScenarioDef, rule_set: RuleSet, seed_override: int = -1) -> void:
	def = scenario
	rules = rule_set
	var seed_value: int = scenario.seed_value if seed_override < 0 else seed_override
	var rng: SimRng = SimRng.new(seed_value)
	_rng = rng
	map = WorldMap.build(scenario, rng)
	field = PheromoneField.new(WorldMap.W, WorldMap.H)
	enemies = EnemySwarm.new(scenario.enemies, rng.next_int(), scenario.hill_seconds)
	enemies.heal_every = scenario.spiders_heal
	random_state = (rng.next_int() & 0x7fffffff) | 1
	stock = scenario.start_stock
	capacity = maxi(scenario.max_ants, scenario.workers + scenario.soldiers)
	for list: PackedFloat32Array in [x, y, previous_x, previous_y, heading, energy, charge, lane]:
		list.resize(capacity)
	for list: PackedByteArray in [carrying, tainted, caste, alive, hp, rule_of]:
		list.resize(capacity)
	crowd.resize(WorldMap.CELLS)
	rule_hits.resize(RuleSet.CASTES * HIT_STRIDE)
	deaths_under.resize(RuleSet.CASTES * HIT_STRIDE)
	_hits_taken.resize(RuleSet.CASTES * HIT_STRIDE)
	_find_sources()
	_queued[RuleSet.WORKER] = scenario.workers
	_queued[RuleSet.SOLDIER] = scenario.soldiers


## Every smell of the land gets weaker from its middle outward, so ants can climb it.
func _find_sources() -> void:
	for scent: Vector4i in def.scents:
		for cell: int in WorldMap.cells_around(scent.x, scent.y, scent.z):
			if map.terrain[cell] == WorldMap.ROCK:
				continue
			@warning_ignore("integer_division")
			var at: Vector2 = Vector2(cell % WorldMap.W, cell / WorldMap.W)
			var share: float = at.distance_to(Vector2(scent.x, scent.y)) / float(scent.z + 1)
			_source_at.append(cell * PheromoneField.CHANNELS + scent.w)
			_source_strength.append(exp(-SCENT_SLOPE * share) * AntLoop.FIELD_CAP)
	_refresh_sources()


func _refresh_sources() -> void:
	var data: PackedFloat32Array = field.data
	for index: int in _source_at.size():
		data[_source_at[index]] = _source_strength[index] / field.scale


func seconds() -> float:
	return float(tick) / float(TICKS_PER_SECOND)


## Ants that are alive or still waiting to leave the nest.
func colony_size() -> int:
	return alive_count + _queued[0] + _queued[1]


func alive_of(ant_caste: int) -> int:
	var total: int = 0
	for index: int in count:
		total += int(alive[index] != 0 and caste[index] == ant_caste)
	return total


func food_goal_progress() -> float:
	if def.goal_food <= 0:
		return 1.0
	return clampf(float(stock) / float(def.goal_food), 0.0, 1.0)


## Ants the colony paid with, for the leaf: dead ones and those in a bridge.
func losses() -> int:
	return deaths + bridged


## Seconds until the next flood or frost, -1 when there is none or it is here now.
func seconds_to_weather() -> int:
	var period: int = def.weather_period() * TICKS_PER_SECOND
	if period <= 0 or map.flooded or freezing:
		return -1
	var start: int = period - def.weather_duration() * TICKS_PER_SECOND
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
	for index: int in result.size():
		_hits_taken[index] += result[index]
	rule_hits.fill(0)
	return result


## The same counters for the whole run so far.
func total_rule_hits() -> PackedInt32Array:
	var result: PackedInt32Array = rule_hits.duplicate()
	for index: int in result.size():
		result[index] += _hits_taken[index]
	return result


func take_events() -> PackedFloat32Array:
	var result: PackedFloat32Array = events
	events = PackedFloat32Array()
	return result


## Number that changes when anything about the run differs. For determinism tests.
func state_hash() -> int:
	var parts: Array = [tick, stock, delivered, deaths, kills, alive_count, random_state, bridged]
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
	lane[index] = _next_random()
	crowd[int(at_y) * WorldMap.W + int(at_x)] += 1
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
	if tick % SCENT_EVERY_TICKS == 0 and not _source_at.is_empty():
		_refresh_sources()
	_loop.run(self, tick % PHASES)
	if tick % ENEMY_EVERY_TICKS == 0:
		_update_enemies()
	if tick % OUTCOME_EVERY_TICKS == 0:
		_check_outcome()
	if def.regrow_seconds > 0 and tick % (def.regrow_seconds * TICKS_PER_SECOND) == 0:
		_regrow()


func _next_random() -> float:
	random_state = (random_state * 1103515245 + 12345) & 0x7fffffff
	return float(random_state) * AntLoop.RANDOM_SCALE


func add_event(kind: int, at_x: float, at_y: float) -> void:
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
	var period: int = def.weather_period() * TICKS_PER_SECOND
	if period <= 0:
		return
	var start: int = period - def.weather_duration() * TICKS_PER_SECOND
	var at: int = tick % period
	storm = at >= start - STORM_WARNING_SECONDS * TICKS_PER_SECOND
	if def.flood_period <= 0:
		if at >= start and not freezing:
			add_event(EVENT_FROST, float(map.nest.x), float(map.nest.y))
		freezing = at >= start
		return
	map.set_storm(storm)
	if not map.set_flooded(at >= start):
		return
	if not map.flooded:
		return
	add_event(EVENT_FLOOD, float(map.nest.x), float(map.nest.y))
	field.clear_where(map.terrain, WorldMap.FLOODPLAIN)
	for index: int in count:
		if alive[index] == 0:
			continue
		if map.blocked[int(y[index]) * WorldMap.W + int(x[index])] != 0:
			kill_ant(index, DeathCause.DROWNED)


## The ant lies down in the water and stays there: one passable cell for one ant.
func join_bridge(index: int, cell: int) -> void:
	if not map.build_bridge(cell):
		return
	_remove(index)
	bridged += 1
	@warning_ignore("integer_division")
	var row: int = cell / WorldMap.W
	add_event(EVENT_BRIDGE, float(cell % WorldMap.W) + 0.5, float(row) + 0.5)


func count_kill(enemy: int) -> void:
	kills += 1
	add_event(EVENT_ENEMY_DIED, enemies.x[enemy], enemies.y[enemy])
	var at_x: int = int(enemies.x[enemy])
	var at_y: int = int(enemies.y[enemy])
	var cells: PackedInt32Array = WorldMap.cells_around(at_x, at_y, 1)
	for piece: int in def.prey:
		var cell: int = cells[piece % cells.size()]
		if map.blocked[cell] == 0:
			map.add_food(cell)


func _remove(index: int) -> void:
	alive[index] = 0
	crowd[int(y[index]) * WorldMap.W + int(x[index])] -= 1
	alive_count -= 1
	_free.append(index)


func kill_ant(index: int, cause: DeathCause) -> void:
	_remove(index)
	deaths_by[cause] += 1
	deaths_under[caste[index] * HIT_STRIDE + mini(rule_of[index], RuleSet.MAX_RULES)] += 1
	deaths += 1
	add_event(EVENT_ANT_DIED, x[index], y[index])


## One ant eats at the nest. A piece of food feeds several.
func eat_meal() -> void:
	_meals += 1
	if _meals >= MEALS_PER_FOOD:
		_meals = 0
		stock -= 1


## A toadstool in the larder spoils food that was already there.
func spoil(at_x: float, at_y: float) -> void:
	stock = maxi(stock - SPOILS, 0)
	spoiled += 1
	add_event(EVENT_SPOILED, at_x, at_y)


func deliver(at_x: float, at_y: float) -> void:
	stock += 1
	delivered += 1
	add_event(EVENT_DELIVER, at_x, at_y)
	if def.brood_cost <= 0:
		return
	_brood_progress += 1
	if _brood_progress >= def.brood_cost and colony_size() < def.max_ants:
		_brood_progress = 0
		hatched += 1
		_queued[RuleSet.SOLDIER if def.brood_soldiers else RuleSet.WORKER] += 1
		add_event(EVENT_HATCH, float(map.nest.x), float(map.nest.y))


func _update_enemies() -> void:
	var before: int = enemies.count
	var taken: int = enemies.step(tick, map, stock, crowd)
	if enemies.count > before:
		var last: int = enemies.count - 1
		add_event(EVENT_ENEMY_ARRIVED, enemies.x[last], enemies.y[last])
	if taken > 0:
		stock -= taken
		stolen += taken
		add_event(EVENT_STOLEN, float(map.nest.x), float(map.nest.y))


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
	var hill_done: bool = not def.goal_hill or enemies.hills_left() == 0
	var has_goal: bool = def.goal_food > 0 or def.goal_kills > 0 or def.goal_hill
	has_goal = has_goal and not def.goal_hold
	if has_goal and food_done and kills_done and hill_done:
		outcome = Outcome.WON
	elif def.max_deaths > 0 and deaths > def.max_deaths:
		lose_reason = LoseReason.LOSSES
	elif def.time_limit > 0 and tick >= def.time_limit * TICKS_PER_SECOND:
		if def.goal_hold and food_done:
			outcome = Outcome.WON
			return
		lose_reason = LoseReason.TIME
	elif colony_size() <= 0:
		lose_reason = LoseReason.EXTINCT
	if lose_reason != LoseReason.NONE:
		outcome = Outcome.LOST
