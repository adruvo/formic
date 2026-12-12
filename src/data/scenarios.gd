class_name Scenarios
extends RefCounted
## The scenario table: the eight tutorial scenarios of the slice (the demo), the sandbox
## and the little colony that lives behind the main menu.

const W: int = RuleSet.WORKER
const S: int = RuleSet.SOLDIER
const SANDBOX_ID: String = "sandbox"
const MENU_ID: String = "menu"

static var _cache: Array[ScenarioDef] = []


## The scenarios of the campaign in play order. The list is a copy: callers may change it.
static func all() -> Array[ScenarioDef]:
	if _cache.is_empty():
		_cache = [
			_first_crumbs(),
			_highway(),
			_own_road(),
			_from_scratch(),
			_beetle_road(),
			_alarm(),
			_long_haul(),
			_storm_season(),
		]
		for index: int in _cache.size():
			_cache[index].index = index
	return _cache.duplicate()


static func ids() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for def: ScenarioDef in all():
		result.append(def.id)
	return result


## Scenario by id, including "sandbox" and "menu". Null when unknown.
static func by_id(id: String) -> ScenarioDef:
	if id == SANDBOX_ID:
		return sandbox()
	if id == MENU_ID:
		return menu_colony()
	for def: ScenarioDef in all():
		if def.id == id:
			return def
	return null


static func sandbox() -> ScenarioDef:
	var def: ScenarioDef = _base(SANDBOX_ID, 77)
	def.is_sandbox = true
	def.index = all().size()
	def.nest = Vector2i(48, 30)
	def.food = [
		Vector3i(14, 12, 3),
		Vector3i(82, 12, 3),
		Vector3i(14, 48, 3),
		Vector3i(82, 48, 3),
		Vector3i(48, 9, 2),
		Vector3i(48, 51, 2),
		Vector3i(26, 30, 2),
		Vector3i(70, 30, 2),
	]
	def.food_per_cell = 9
	def.pebbles = 26
	def.workers = 260
	def.soldiers = 30
	def.max_ants = 2000
	def.brood_cost = 2
	def.regrow_seconds = 5
	def.time_limit = 0
	def.uses_soldiers = true
	def.enemies = [
		Vector4i(40, ScenarioDef.ENEMY_BEETLE, 30, 14),
		Vector4i(90, ScenarioDef.ENEMY_BEETLE, 66, 44),
		Vector4i(150, ScenarioDef.ENEMY_RAIDER, 6, 6),
		Vector4i(150, ScenarioDef.ENEMY_RAIDER, 89, 53),
	]
	def.cards = Cards.all_ids()
	def.preset_free = _forager(0, true) + _guard()
	return def


static func menu_colony() -> ScenarioDef:
	var def: ScenarioDef = _base(MENU_ID, 2026)
	def.is_sandbox = true
	def.nest = Vector2i(66, 32)
	def.food = [
		Vector3i(86, 12, 3),
		Vector3i(88, 50, 3),
		Vector3i(44, 8, 2),
		Vector3i(46, 52, 3),
		Vector3i(76, 6, 2),
	]
	def.food_per_cell = 30
	def.rock_circles = [Vector3i(58, 18, 3), Vector3i(80, 34, 2), Vector3i(54, 44, 3)]
	def.pebbles = 10
	def.workers = 220
	def.max_ants = 520
	def.brood_cost = 2
	def.regrow_seconds = 20
	def.time_limit = 0
	def.cards = Cards.all_ids()
	def.preset_free = _forager(0, true)
	return def


static func _base(id: String, seed_value: int) -> ScenarioDef:
	var def: ScenarioDef = ScenarioDef.new()
	def.id = id
	def.seed_value = seed_value
	def.title_key = "SCENARIO_%s" % id.to_upper()
	def.brief_key = "SCENARIO_%s_BRIEF" % id.to_upper()
	return def


## One rule as a flat list, empty slots are left out.
static func _rule(
	caste: int, rule: int, when_a: int, when_b: int, action: int, marker: int = Cards.NONE
) -> PackedInt32Array:
	var list: PackedInt32Array = PackedInt32Array()
	var slots: PackedInt32Array = [when_a, when_b, action, marker]
	for slot: int in RuleSet.STRIDE:
		if slots[slot] != Cards.NONE:
			list.append_array(PackedInt32Array([caste, rule, slot, slots[slot]]))
	return list


static func _grab(rule: int) -> PackedInt32Array:
	return _rule(W, rule, Cards.C_SEES_FOOD, Cards.C_NOT_CARRYING, Cards.A_GRAB)


static func _drop(rule: int) -> PackedInt32Array:
	return _rule(W, rule, Cards.C_CARRYING, Cards.C_AT_NEST, Cards.A_DROP)


## The complete forager program starting at a rule index.
static func _forager(first: int, trail: bool) -> PackedInt32Array:
	var marker: int = Cards.M_LAY_A if trail else Cards.NONE
	return (
		_grab(first)
		+ _drop(first + 1)
		+ _rule(W, first + 2, Cards.C_CARRYING, Cards.NONE, Cards.A_GO_HOME, marker)
		+ _rule(W, first + 3, Cards.C_SMELLS_A, Cards.NONE, Cards.A_FOLLOW_A)
		+ _rule(W, first + 4, Cards.NONE, Cards.NONE, Cards.A_WANDER)
	)


## Soldiers that fight what they see and patrol the food trail.
static func _guard() -> PackedInt32Array:
	return (
		_rule(S, 0, Cards.C_SEES_ENEMY, Cards.NONE, Cards.A_ATTACK)
		+ _rule(S, 2, Cards.C_SMELLS_A, Cards.NONE, Cards.A_FOLLOW_A)
		+ _rule(S, 3, Cards.NONE, Cards.NONE, Cards.A_WANDER)
	)


static func _first_crumbs() -> ScenarioDef:
	var def: ScenarioDef = _base("crumbs", 11)
	def.nest = Vector2i(24, 30)
	def.food = [Vector3i(40, 20, 2), Vector3i(42, 40, 2), Vector3i(26, 47, 2), Vector3i(46, 30, 2)]
	def.food_per_cell = 5
	def.pebbles = 12
	def.workers = 30
	def.max_ants = 30
	def.goal_food = 40
	def.time_limit = 240
	def.par_time = 60
	def.par_cards = 9
	def.cards = [Cards.A_WANDER]
	def.unlocks = [Cards.A_WANDER]
	def.preset_locked = (
		_grab(0) + _drop(1) + _rule(W, 2, Cards.C_CARRYING, Cards.NONE, Cards.A_GO_HOME)
	)
	def.solution = _rule(W, 3, Cards.NONE, Cards.NONE, Cards.A_WANDER)
	def.hints = def.solution
	return def


static func _highway() -> ScenarioDef:
	var def: ScenarioDef = _base("highway", 22)
	def.nest = Vector2i(14, 44)
	def.food = [Vector3i(78, 16, 4)]
	def.food_per_cell = 6
	def.rock_rects = [Rect2i(44, 3, 4, 34)]
	def.rock_circles = [Vector3i(28, 22, 3), Vector3i(66, 40, 4)]
	def.pebbles = 8
	def.workers = 40
	def.max_ants = 100
	def.brood_cost = 4
	def.goal_food = 60
	def.time_limit = 240
	def.par_time = 160
	def.par_cards = 12
	def.cards = [Cards.M_LAY_A, Cards.A_WANDER]
	def.unlocks = [Cards.M_LAY_A]
	def.preset_locked = _forager(0, false)
	def.solution = PackedInt32Array([W, 2, RuleSet.SLOT_MARKER, Cards.M_LAY_A])
	def.hints = def.solution
	return def


static func _own_road() -> ScenarioDef:
	var def: ScenarioDef = _base("road", 33)
	def.nest = Vector2i(48, 30)
	def.food = [Vector3i(12, 10, 3), Vector3i(84, 50, 3)]
	def.food_per_cell = 6
	def.rock_rects = [Rect2i(26, 3, 3, 30), Rect2i(66, 26, 3, 31)]
	def.rock_circles = [Vector3i(40, 46, 3), Vector3i(58, 12, 3)]
	def.pebbles = 8
	def.workers = 40
	def.max_ants = 100
	def.brood_cost = 4
	def.goal_food = 70
	def.time_limit = 300
	def.par_time = 170
	def.par_cards = 12
	def.cards = [
		Cards.C_CARRYING,
		Cards.C_SMELLS_A,
		Cards.A_GO_HOME,
		Cards.A_FOLLOW_A,
		Cards.A_WANDER,
		Cards.M_LAY_A,
	]
	def.unlocks = [Cards.C_SMELLS_A, Cards.A_FOLLOW_A, Cards.A_GO_HOME, Cards.C_CARRYING]
	def.preset_locked = _grab(0) + _drop(1)
	def.solution = (
		_rule(W, 2, Cards.C_CARRYING, Cards.NONE, Cards.A_GO_HOME, Cards.M_LAY_A)
		+ _rule(W, 3, Cards.C_SMELLS_A, Cards.NONE, Cards.A_FOLLOW_A)
		+ _rule(W, 4, Cards.NONE, Cards.NONE, Cards.A_WANDER)
	)
	def.hints = def.solution
	return def


static func _from_scratch() -> ScenarioDef:
	var def: ScenarioDef = _base("scratch", 44)
	def.nest = Vector2i(48, 30)
	def.food = [Vector3i(12, 12, 2), Vector3i(84, 12, 2), Vector3i(12, 48, 2), Vector3i(84, 48, 2)]
	def.food_per_cell = 6
	def.rock_circles = [Vector3i(30, 30, 4), Vector3i(66, 30, 4), Vector3i(48, 12, 3)]
	def.pebbles = 12
	def.workers = 50
	def.max_ants = 110
	def.brood_cost = 4
	def.goal_food = 160
	def.time_limit = 300
	def.par_time = 110
	def.par_cards = 12
	def.cards = _campaign_cards([])
	def.unlocks = [Cards.A_GRAB, Cards.A_DROP, Cards.C_SEES_FOOD, Cards.C_AT_NEST, Cards.C_CHANCE]
	def.solution = _forager(0, true)
	def.hints = _grab(0) + _drop(1)
	return def


static func _beetle_road() -> ScenarioDef:
	var def: ScenarioDef = _base("beetles", 55)
	def.nest = Vector2i(14, 30)
	def.food = [Vector3i(82, 30, 4)]
	def.food_per_cell = 6
	def.rock_rects = [Rect2i(40, 3, 6, 21), Rect2i(40, 36, 6, 21)]
	def.rock_circles = [Vector3i(62, 16, 4), Vector3i(62, 44, 4)]
	def.pebbles = 6
	def.workers = 50
	def.soldiers = 14
	def.max_ants = 120
	def.brood_cost = 5
	def.goal_food = 60
	def.goal_kills = 2
	def.time_limit = 300
	def.par_time = 170
	def.par_cards = 17
	def.uses_soldiers = true
	def.enemies = [
		Vector4i(0, ScenarioDef.ENEMY_BEETLE, 43, 30),
		Vector4i(0, ScenarioDef.ENEMY_BEETLE, 64, 30),
	]
	def.cards = _campaign_cards([Cards.C_SEES_ENEMY, Cards.A_ATTACK])
	def.unlocks = [Cards.C_SEES_ENEMY, Cards.A_ATTACK]
	def.preset_free = _forager(0, true)
	def.solution = (
		_rule(S, 0, Cards.C_SEES_ENEMY, Cards.NONE, Cards.A_ATTACK)
		+ _rule(S, 1, Cards.C_SMELLS_A, Cards.NONE, Cards.A_FOLLOW_A)
		+ _rule(S, 2, Cards.NONE, Cards.NONE, Cards.A_WANDER)
	)
	def.hints = def.solution
	return def


static func _alarm() -> ScenarioDef:
	var def: ScenarioDef = _base("alarm", 66)
	def.nest = Vector2i(48, 30)
	def.food = [Vector3i(12, 12, 3), Vector3i(84, 48, 3)]
	def.food_per_cell = 7
	def.rock_circles = [Vector3i(30, 34, 4), Vector3i(66, 24, 4), Vector3i(48, 10, 3)]
	def.pebbles = 8
	def.workers = 50
	def.soldiers = 16
	def.max_ants = 120
	def.brood_cost = 5
	def.start_stock = 10
	def.goal_food = 140
	def.max_deaths = 25
	def.time_limit = 300
	def.par_time = 170
	def.par_cards = 21
	def.uses_soldiers = true
	def.enemies = [
		Vector4i(15, ScenarioDef.ENEMY_BEETLE, 18, 18),
		Vector4i(30, ScenarioDef.ENEMY_BEETLE, 78, 42),
		Vector4i(40, ScenarioDef.ENEMY_RAIDER, 90, 6),
		Vector4i(42, ScenarioDef.ENEMY_RAIDER, 90, 8),
		Vector4i(70, ScenarioDef.ENEMY_BEETLE, 30, 22),
		Vector4i(100, ScenarioDef.ENEMY_BEETLE, 66, 38),
		Vector4i(80, ScenarioDef.ENEMY_RAIDER, 6, 52),
		Vector4i(82, ScenarioDef.ENEMY_RAIDER, 6, 54),
		Vector4i(84, ScenarioDef.ENEMY_RAIDER, 8, 54),
		Vector4i(130, ScenarioDef.ENEMY_RAIDER, 90, 6),
		Vector4i(132, ScenarioDef.ENEMY_RAIDER, 6, 6),
	]
	def.cards = _campaign_cards(
		[
			Cards.C_SEES_ENEMY,
			Cards.A_ATTACK,
			Cards.A_FLEE,
			Cards.C_SMELLS_B,
			Cards.A_FOLLOW_B,
			Cards.M_LAY_B
		]
	)
	def.unlocks = [Cards.A_FLEE, Cards.M_LAY_B, Cards.C_SMELLS_B, Cards.A_FOLLOW_B]
	def.preset_free = (
		_forager(1, true) + _rule(S, 0, Cards.C_SEES_ENEMY, Cards.NONE, Cards.A_ATTACK)
	)
	def.solution = (
		_rule(W, 0, Cards.C_SEES_ENEMY, Cards.NONE, Cards.A_FLEE, Cards.M_LAY_B)
		+ _rule(S, 1, Cards.C_SMELLS_B, Cards.NONE, Cards.A_FOLLOW_B)
		+ _rule(S, 2, Cards.NONE, Cards.NONE, Cards.A_WANDER)
	)
	def.hints = def.solution
	return def


static func _long_haul() -> ScenarioDef:
	var def: ScenarioDef = _base("haul", 77)
	def.nest = Vector2i(12, 30)
	def.food = [Vector3i(84, 12, 3), Vector3i(84, 48, 3)]
	def.food_per_cell = 7
	def.rock_rects = [Rect2i(42, 16, 3, 28)]
	def.pebbles = 10
	def.workers = 60
	def.max_ants = 60
	def.start_stock = 40
	def.energy_seconds = 100
	def.hunger = true
	def.goal_food = 90
	def.max_deaths = 6
	def.time_limit = 330
	def.par_time = 210
	def.par_cards = 14
	def.cards = _campaign_cards([Cards.C_HUNGRY, Cards.C_STOCK_LOW])
	def.unlocks = [Cards.C_HUNGRY, Cards.C_STOCK_LOW]
	def.preset_free = _forager(1, true)
	def.solution = _rule(W, 0, Cards.C_HUNGRY, Cards.NONE, Cards.A_GO_HOME)
	def.hints = def.solution
	return def


static func _storm_season() -> ScenarioDef:
	var def: ScenarioDef = _base("storm", 88)
	def.nest = Vector2i(14, 30)
	def.food = [Vector3i(68, 16, 3), Vector3i(70, 44, 3)]
	def.food_per_cell = 8
	def.flood_rects = [Rect2i(34, 3, 13, 54)]
	def.rock_circles = [Vector3i(26, 14, 3), Vector3i(26, 46, 3), Vector3i(60, 30, 3)]
	def.pebbles = 6
	def.workers = 60
	def.soldiers = 12
	def.max_ants = 72
	def.flood_period = 70
	def.flood_duration = 8
	def.goal_food = 160
	def.max_deaths = 4
	def.time_limit = 360
	def.par_time = 240
	def.par_cards = 19
	def.uses_soldiers = true
	def.enemies = [
		Vector4i(95, ScenarioDef.ENEMY_RAIDER, 8, 6),
		Vector4i(97, ScenarioDef.ENEMY_RAIDER, 8, 54),
		Vector4i(170, ScenarioDef.ENEMY_RAIDER, 22, 6),
	]
	def.cards = _campaign_cards(
		[
			Cards.C_SEES_ENEMY,
			Cards.A_ATTACK,
			Cards.A_FLEE,
			Cards.C_SMELLS_B,
			Cards.A_FOLLOW_B,
			Cards.M_LAY_B,
			Cards.C_HUNGRY,
			Cards.C_STOCK_LOW,
			Cards.C_STORM,
		]
	)
	def.unlocks = [Cards.C_STORM, Cards.C_SMELLS_C, Cards.A_FOLLOW_C, Cards.M_LAY_C]
	def.preset_free = (
		_forager(1, true) + _rule(S, 0, Cards.C_SEES_ENEMY, Cards.NONE, Cards.A_ATTACK)
	)
	def.solution = _rule(W, 0, Cards.C_STORM, Cards.NONE, Cards.A_GO_HOME)
	def.hints = def.solution
	return def


## The cards every later scenario offers, plus the ones named.
static func _campaign_cards(extra: PackedInt32Array) -> PackedInt32Array:
	var list: PackedInt32Array = [
		Cards.C_CARRYING,
		Cards.C_NOT_CARRYING,
		Cards.C_SEES_FOOD,
		Cards.C_AT_NEST,
		Cards.C_SMELLS_A,
		Cards.C_CHANCE,
		Cards.A_WANDER,
		Cards.A_GRAB,
		Cards.A_DROP,
		Cards.A_GO_HOME,
		Cards.A_FOLLOW_A,
		Cards.M_LAY_A,
	]
	list.append_array(extra)
	list.sort()
	return list
