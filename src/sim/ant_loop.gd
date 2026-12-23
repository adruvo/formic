class_name AntLoop
extends RefCounted
## The hot path: one update for a quarter of the ants. Written flat on purpose (no calls,
## no allocations, local references to the packed arrays of ColonySim).
##
## What an ant perceives is packed into a bit mask ("facts", bit = condition card id - 1).
## The rule it runs comes from a lookup table indexed by caste and facts, so the length of
## the program costs nothing. The table fills itself while the colony runs and is cleared
## when the player edits a card.

const FACT_BITS: int = 16
const FACTS: int = 1 << FACT_BITS
const NO_RULE: int = 255
## An answer of the table in one number: the action, then the rule, the counter it goes to and
## the marker (0 for none, else the channel + 1).
const UNKNOWN: int = -1
const PLAN_RULE: int = 6
const PLAN_COUNTER: int = 14
const PLAN_MARKER: int = 18
const FACT_CARRYING: int = 1
const FACT_EMPTY: int = 2
const FACT_SEES_FOOD: int = 4
const FACT_AT_NEST: int = 8
const FACT_SMELLS_A: int = 16
const FACT_SMELLS_B: int = 32
const FACT_SMELLS_C: int = 64
const FACT_ENEMY: int = 128
const FACT_HUNGRY: int = 256
const FACT_CHANCE: int = 512
const FACT_STOCK_LOW: int = 1024
const FACT_STORM: int = 2048
const FACT_FAR: int = 4096
const FACT_SCOUT: int = 8192
const FACT_HURT: int = 16384
const FACT_BARRIER: int = 32768

const SPEED: float = 0.3
const WANDER_TURN: float = 0.9
const SENSE_DISTANCE: float = 2.2
const SENSE_COS: float = 0.8253
const SENSE_SIN: float = 0.5646
const FOLLOW_TURN: float = 0.4
const SMELL_THRESHOLD: float = 0.03
const DEPOSIT: float = 1.0
## Steps around the middle of the nest where no trail holds. Ants that wait on the mound
## still smell what leads up to it.
const SCENTLESS: int = 1
const FIELD_CAP: float = 10.0
const CHARGE_DECAY: float = 0.99
const GRAB_REACH_SQUARED: float = 0.8
const SEE_ENEMY_SQUARED: float = 36.0
const BITE_REACH_SQUARED: float = 2.6
const ATTACK_REACH_SQUARED: float = 2.0
const HUNGRY_BELOW: float = 0.35
const EAT_BELOW: float = 0.55
## Steps from the nest from which on an ant is far away.
const FAR_FROM: int = 34
## One ant in this many is born a scout and stays one.
const SCOUT_EVERY: int = 3
const DIG_REACH_SQUARED: float = 2.2
const BRIDGE_REACH_SQUARED: float = 1.8
## Steps from the nest that still give shelter from frost.
const SHELTER: int = 5
const FREEZE_CHANCE: float = 0.022
const HEAL_CHANCE: float = 0.12
const RANDOM_SCALE: float = 1.0 / 2147483648.0
const DAMAGE: PackedInt32Array = [1, 3]

## Ants in one cell before they start to push each other aside.
const CROWDED: int = 2
const JOSTLE: float = 0.16
## Colony size at which the lanes of a trail reach their full width.
const FULL_LANES_AT: float = 420.0
## How strongly the outermost ant prefers the right side of a trail it follows.
const LANE_PULL: float = 2.6
## How far (radians) the outermost ant walking home keeps to the right.
const LANE_SWING: float = 0.42

var _plans: PackedInt32Array = PackedInt32Array()
var _version: int = -1
## Per active rule: [needed facts, action, marker, rule index], caste after caste.
var _needs: PackedInt32Array = PackedInt32Array()
var _first: PackedInt32Array = PackedInt32Array()
var _used_facts: int = 0


## Facts that a rule needs before it runs.
static func facts_of(condition_a: int, condition_b: int) -> int:
	var facts: int = 0
	for card: int in [condition_a, condition_b]:
		if card != Cards.NONE:
			facts |= 1 << (card - 1)
	return facts


## Card "1 in 4": every few seconds it is another quarter of the ants. The loop has this line
## written out.
static func in_the_mood(index: int, tick: int) -> bool:
	return ((index * 7919 + ((tick >> 8) + index) * 104729) & 1023) < 256


## Reads the cards when they changed since the last tick.
func prepare(rules: RuleSet) -> void:
	if rules.version == _version:
		return
	_version = rules.version
	_plans.resize(RuleSet.CASTES * FACTS)
	_plans.fill(UNKNOWN)
	_needs.clear()
	_first.clear()
	_used_facts = 0
	for caste: int in RuleSet.CASTES:
		_first.append(_needs.size())
		for rule: int in RuleSet.MAX_RULES:
			var action: int = rules.card_at(caste, rule, RuleSet.SLOT_ACTION)
			if action == Cards.NONE:
				continue
			var need: int = facts_of(rules.card_at(caste, rule, 0), rules.card_at(caste, rule, 1))
			_used_facts |= need
			_needs.append(need)
			_needs.append(rule)
	_first.append(_needs.size())


## What an ant of a caste does when it perceives these facts, packed, and kept for the next one.
func _plan(rules: RuleSet, kind: int, facts: int) -> int:
	var plan: int = NO_RULE << PLAN_RULE | (kind * 7 + 6) << PLAN_COUNTER
	for at: int in range(_first[kind], _first[kind + 1], 2):
		if facts & _needs[at] != _needs[at]:
			continue
		var rule: int = _needs[at + 1]
		plan = rules.card_at(kind, rule, RuleSet.SLOT_ACTION)
		plan |= rule << PLAN_RULE | (kind * 7 + rule) << PLAN_COUNTER
		var marker: int = rules.card_at(kind, rule, RuleSet.SLOT_MARKER)
		if marker != Cards.NONE:
			plan |= (marker - Cards.M_LAY_A + 1) << PLAN_MARKER
		break
	_plans[kind * FACTS + facts] = plan
	return plan


func run(sim: ColonySim, phase: int) -> void:
	prepare(sim.rules)
	var w: int = WorldMap.W
	var map: WorldMap = sim.map
	var enemies: EnemySwarm = sim.enemies
	var x: PackedFloat32Array = sim.x
	var y: PackedFloat32Array = sim.y
	var previous_x: PackedFloat32Array = sim.previous_x
	var previous_y: PackedFloat32Array = sim.previous_y
	var heading: PackedFloat32Array = sim.heading
	var charge: PackedFloat32Array = sim.charge
	var lane: PackedFloat32Array = sim.lane
	var alive: PackedByteArray = sim.alive
	var carrying: PackedByteArray = sim.carrying
	var caste: PackedByteArray = sim.caste
	var rule_of: PackedByteArray = sim.rule_of
	var rule_hits: PackedInt32Array = sim.rule_hits
	var crowd: PackedInt32Array = sim.crowd
	var scents: PackedFloat32Array = sim.field.data
	var blocked: PackedByteArray = map.blocked
	var terrain: PackedByteArray = map.terrain
	var food_near: PackedInt32Array = map.food_near
	var home_angle: PackedFloat32Array = map.home_angle
	var home_dist: PackedInt32Array = map.home_dist
	var place: PackedInt32Array = map.place
	var plans: PackedInt32Array = _plans
	var smell_min: float = SMELL_THRESHOLD / sim.field.scale
	var deposit: float = DEPOSIT / sim.field.scale
	var cap: float = FIELD_CAP / sim.field.scale
	var has_enemies: bool = enemies.alive_count > 0
	var enemy_grid: PackedInt32Array = enemies.grid
	var enemy_x: PackedFloat32Array = enemies.x
	var enemy_y: PackedFloat32Array = enemies.y
	var enemy_girth: PackedFloat32Array = enemies.girth
	var work_near: PackedInt32Array = map.work_near
	var has_work: bool = map.has_work
	var freezing: bool = sim.freezing
	var freeze_chance: float = FREEZE_CHANCE if freezing else sim.def.chill
	var cold: bool = freeze_chance > 0.0
	var warm: PackedByteArray = map.warm
	var hp: PackedByteArray = sim.hp
	var max_hp: PackedInt32Array = ColonySim.MAX_HP
	var hunger: bool = sim.def.hunger
	var hunger_step: float = 1.0 / float(maxi(sim.def.energy_seconds, 1) * 15)
	var common: int = 0
	if sim.stock < sim.def.stock_low_limit:
		common |= FACT_STOCK_LOW
	if sim.storm:
		common |= FACT_STORM
	var rain: bool = sim.storm
	var smells_a: bool = _used_facts & FACT_SMELLS_A != 0
	var smells_bc: bool = _used_facts & (FACT_SMELLS_B | FACT_SMELLS_C) != 0
	var moody: bool = _used_facts & FACT_CHANCE != 0
	var scouts: bool = _used_facts & FACT_SCOUT != 0
	var mood_tick: int = sim.tick >> 8
	var spread: float = clampf(float(sim.alive_count) / FULL_LANES_AT, 0.12, 1.0)
	var pull: float = LANE_PULL * spread
	var swing: float = LANE_SWING * spread
	var wounds: bool = sim.wounds
	var random: int = sim.random_state
	for i: int in range(phase, sim.count, ColonySim.PHASES):
		if alive[i] == 0:
			continue
		var ax: float = x[i]
		var ay: float = y[i]
		var angle: float = heading[i]
		var cell: int = int(ay) * w + int(ax)
		var load: int = carrying[i]
		var kind: int = caste[i]
		var facts: int = common + 2 - load + place[cell]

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
				if enemy_gap < SEE_ENEMY_SQUARED:
					facts |= FACT_ENEMY
				if enemy_gap < BITE_REACH_SQUARED * enemy_girth[enemy]:
					random = (random * 1103515245 + 12345) & 0x7fffffff
					if float(random) * RANDOM_SCALE < EnemySwarm.BITE_CHANCE[enemies.kind[enemy]]:
						var bite: int = EnemySwarm.BITE[enemies.kind[enemy]]
						if hp[i] <= bite:
							sim.kill_ant(i, ColonySim.DeathCause.BITTEN)
							continue
						hp[i] -= bite
						wounds = true

		if hunger:
			var fuel: float = sim.energy[i] - hunger_step
			if fuel < EAT_BELOW and sim.stock > 0 and home_dist[cell] <= 2:
				fuel = 1.0
				sim.eat_meal()
			if fuel <= 0.0:
				sim.kill_ant(i, ColonySim.DeathCause.STARVED)
				continue
			sim.energy[i] = fuel
			if fuel < HUNGRY_BELOW:
				facts |= FACT_HUNGRY

		if cold and home_dist[cell] > SHELTER and warm[cell] == 0:
			random = (random * 1103515245 + 12345) & 0x7fffffff
			if float(random) * RANDOM_SCALE < freeze_chance:
				if hp[i] <= 1:
					sim.kill_ant(i, ColonySim.DeathCause.FROZEN)
					continue
				hp[i] -= 1
				wounds = true
		if wounds:
			var health: int = hp[i]
			if health < max_hp[kind]:
				if health * 2 <= max_hp[kind]:
					facts |= FACT_HURT
				if home_dist[cell] <= SHELTER:
					random = (random * 1103515245 + 12345) & 0x7fffffff
					if float(random) * RANDOM_SCALE < HEAL_CHANCE:
						hp[i] = health + 1

		var target: int = food_near[cell]
		if target >= 0:
			facts |= FACT_SEES_FOOD
		if scouts and i % SCOUT_EVERY == 0:
			facts |= FACT_SCOUT
		if has_work and work_near[cell] >= 0:
			facts |= FACT_BARRIER
		if smells_a and scents[cell * 3] > smell_min:
			facts |= FACT_SMELLS_A
		if smells_bc:
			if scents[cell * 3 + 1] > smell_min:
				facts |= FACT_SMELLS_B
			if scents[cell * 3 + 2] > smell_min:
				facts |= FACT_SMELLS_C
		if moody and ((i * 7919 + (mood_tick + i) * 104729) & 1023) < 256:
			facts |= FACT_CHANCE

		var plan: int = plans[kind * FACTS + facts]
		if plan < 0:
			plan = _plan(sim.rules, kind, facts)
		var action: int = plan & 63

		var pace: float = SPEED
		var wary: bool = false
		random = (random * 1103515245 + 12345) & 0x7fffffff
		var roll: float = float(random) * RANDOM_SCALE - 0.5
		if action >= 24 and action <= 26:
			var channel: int = action - 24
			var ahead_x: float = cos(angle) * SENSE_DISTANCE
			var ahead_y: float = sin(angle) * SENSE_DISTANCE
			var front: float = scents[(int(ay + ahead_y) * w + int(ax + ahead_x)) * 3 + channel]
			var near_x: float = ax + ahead_x * SENSE_COS
			var near_y: float = ay + ahead_y * SENSE_COS
			var side_x: float = ahead_y * SENSE_SIN
			var side_y: float = ahead_x * SENSE_SIN
			var left: float = scents[
				(int(near_y - side_y) * w + int(near_x + side_x)) * 3 + channel
			]
			# Every ant prefers the right side of the trail, some more than others. That gives
			# a trail its width, and ants that come the other way get a lane of their own.
			var right: float = (
				scents[(int(near_y + side_y) * w + int(near_x - side_x)) * 3 + channel]
				* (1.0 + lane[i] * pull)
			)
			if front < smell_min and left < smell_min and right < smell_min:
				# Nothing to follow (old traces do not count): the ant looks around.
				angle += roll * WANDER_TURN
			elif front >= left and front >= right:
				angle += roll * 0.25
			elif left > right:
				angle -= FOLLOW_TURN + roll * 0.2
			else:
				angle += FOLLOW_TURN + roll * 0.2
		elif action == 23:
			angle = home_angle[cell] + roll * 0.5
			if home_dist[cell] > 7:
				angle += lane[i] * swing
			# An ant on its way home never steps onto ground that is about to flood.
			wary = rain
		elif action == 20:
			angle += roll * WANDER_TURN
		elif action == 21:
			if load != 0 or target < 0:
				angle += roll * WANDER_TURN
			else:
				@warning_ignore("integer_division")
				var food_dy: float = float(target / w) + 0.5 - ay
				var food_dx: float = float(target % w) + 0.5 - ax
				if food_dx * food_dx + food_dy * food_dy < GRAB_REACH_SQUARED:
					if map.take_food(target):
						load = 1
						carrying[i] = 1
						angle += PI
						pace = 0.0
						sim.picked += 1
						sim.tainted[i] = map.poison[target]
						sim.add_event(ColonySim.EVENT_PICKUP, ax, ay)
				else:
					angle = atan2(food_dy, food_dx) + roll * 0.3
		elif action == 22:
			pace = 0.0
			if load != 0:
				load = 0
				carrying[i] = 0
				angle += PI
				if place[cell] & FACT_AT_NEST != 0:
					if sim.tainted[i] != 0:
						sim.spoil(ax, ay)
					else:
						sim.deliver(ax, ay)
				else:
					sim.dropped += 1
					if sim.tainted[i] == 0:
						map.add_food(cell)
		elif action == 27:
			if enemy >= 0 and enemy_gap < ATTACK_REACH_SQUARED * enemy_girth[enemy]:
				pace = 0.0
				angle = atan2(enemy_dy, enemy_dx)
				if enemies.hit(enemy, DAMAGE[kind]):
					sim.count_kill(enemy)
					has_enemies = enemies.alive_count > 0
			elif enemy_gap < SEE_ENEMY_SQUARED:
				angle = atan2(enemy_dy, enemy_dx) + roll * 0.6
			else:
				angle += roll * WANDER_TURN
		elif action == 28:
			if enemy_gap < SEE_ENEMY_SQUARED:
				angle = atan2(-enemy_dy, -enemy_dx) + roll
			else:
				angle += roll * WANDER_TURN
		elif action == 29 or action == 30:
			var site: int = work_near[cell]
			if site < 0 or terrain[site] != action - 26:
				angle += roll * WANDER_TURN
			else:
				@warning_ignore("integer_division")
				var site_dy: float = float(site / w) + 0.5 - ay
				var site_dx: float = float(site % w) + 0.5 - ax
				var site_gap: float = site_dx * site_dx + site_dy * site_dy
				angle = atan2(site_dy, site_dx) + roll * 0.4
				if action == 29 and site_gap < DIG_REACH_SQUARED:
					pace = 0.0
					if map.dig(site):
						sim.add_event(ColonySim.EVENT_DUG, float(site % w) + 0.5, ay + site_dy)
				elif action == 30 and site_gap < BRIDGE_REACH_SQUARED:
					sim.join_bridge(i, site)
					continue
		else:
			pace = 0.0

		previous_x[i] = ax
		previous_y[i] = ay
		if pace > 0.0:
			var pressed: int = crowd[cell] - CROWDED
			if pressed > 0:
				# Jostling: in a throng ants swerve around each other.
				angle += roll * JOSTLE * float(pressed if pressed < 8 else 8)
			var next_x: float = ax + cos(angle) * SPEED
			var next_y: float = ay + sin(angle) * SPEED
			var next_cell: int = int(next_y) * w + int(next_x)
			if next_cell == cell:
				# Rounding can put an ant a hair inside a rock. It walks out towards the nest.
				if blocked[cell] != 0:
					next_x = ax + cos(home_angle[cell]) * SPEED
					next_y = ay + sin(home_angle[cell]) * SPEED
					next_cell = int(next_y) * w + int(next_x)
					crowd[cell] -= 1
					crowd[next_cell] += 1
				x[i] = next_x
				y[i] = next_y
			else:
				if blocked[next_cell] != 0 and action == 23:
					# On the way home ants slide along a rock instead of bouncing off it.
					if blocked[int(ay) * w + int(next_x)] == 0:
						next_y = ay
					else:
						next_x = ax
					next_cell = int(next_y) * w + int(next_x)
				if next_cell == cell:
					if blocked[cell] != 0:
						next_x = ax + cos(home_angle[cell]) * SPEED
						next_y = ay + sin(home_angle[cell]) * SPEED
						next_cell = int(next_y) * w + int(next_x)
						crowd[cell] -= 1
						crowd[next_cell] += 1
					x[i] = next_x
					y[i] = next_y
				elif (
					blocked[next_cell] != 0
					or (wary and terrain[next_cell] == 2 and terrain[cell] == 0)
				):
					random = (random * 1103515245 + 12345) & 0x7fffffff
					angle += PI * 0.5 + float(random) * RANDOM_SCALE * PI
				else:
					x[i] = next_x
					y[i] = next_y
					crowd[cell] -= 1
					crowd[next_cell] += 1
					cell = next_cell
		heading[i] = angle

		# A fresh streak of the same rule starts with a strong scent that then fades, so a
		# trail is strongest where the ant began laying it. The scent goes where the ant
		# now stands, so an ant that reacts to a scent by laying it keeps smelling it.
		var chosen: int = plan >> PLAN_RULE & 255
		if plan >= 1 << PLAN_MARKER:
			var scent: float = charge[i] if chosen == rule_of[i] else 1.0
			if home_dist[cell] > SCENTLESS:
				var index: int = cell * 3 + (plan >> PLAN_MARKER) - 1
				var stored: float = scents[index] + deposit * scent
				scents[index] = stored if stored < cap else cap
			charge[i] = scent * CHARGE_DECAY
		rule_of[i] = chosen
		rule_hits[plan >> PLAN_COUNTER & 15] += 1
	sim.random_state = random
	sim.wounds = wounds


## The place facts of every cell from its steps to the nest, see WorldMap.place.
static func places(dist: PackedInt32Array) -> PackedInt32Array:
	var facts: PackedInt32Array = PackedInt32Array()
	facts.resize(dist.size())
	for cell: int in dist.size():
		facts[cell] = place_of(dist[cell])
	return facts


static func place_of(steps: int) -> int:
	if steps <= WorldMap.NEST_RADIUS:
		return FACT_AT_NEST
	return FACT_FAR if steps >= FAR_FROM else 0
