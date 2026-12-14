class_name Scenarios
extends RefCounted
## The scenario table: the thirteen scenarios of the demo, the sandbox and the little
## colony that lives behind the main menu. Every scenario teaches one idea.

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
			_homeward(),
			_highway(),
			_scent(),
			_order(),
			_two_ifs(),
			_own_road(),
			_beetle_road(),
			_restless(),
			_alarm(),
			_long_haul(),
			_storm_season(),
			_from_scratch(),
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
	def.biome = "moss"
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
	def.food_per_cell = 26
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
	def.preset_free = RuleLists.forager(0, true) + RuleLists.guard()
	return def


static func menu_colony() -> ScenarioDef:
	var def: ScenarioDef = _base(MENU_ID, 2026)
	def.biome = "autumn"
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
	def.preset_free = RuleLists.forager(0, true)
	return def


static func _base(id: String, seed_value: int) -> ScenarioDef:
	var def: ScenarioDef = ScenarioDef.new()
	def.id = id
	def.seed_value = seed_value
	def.title_key = "SCENARIO_%s" % id.to_upper()
	def.brief_key = "SCENARIO_%s_BRIEF" % id.to_upper()
	return def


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
	def.hint_level = 3
	def.preset_locked = (
		RuleLists.grab(0)
		+ RuleLists.drop(1)
		+ RuleLists.rule(W, 2, Cards.C_CARRYING, Cards.NONE, Cards.A_GO_HOME)
	)
	def.solution = RuleLists.rule(W, 3, Cards.NONE, Cards.NONE, Cards.A_WANDER)
	return def


static func _homeward() -> ScenarioDef:
	var def: ScenarioDef = _base("homeward", 21)
	def.biome = "autumn"
	def.nest = Vector2i(48, 30)
	def.food = [Vector3i(20, 18, 2), Vector3i(76, 18, 2), Vector3i(24, 46, 2), Vector3i(74, 44, 2)]
	def.food_per_cell = 6
	def.rock_circles = [Vector3i(34, 30, 3), Vector3i(62, 30, 3)]
	def.pebbles = 8
	def.workers = 40
	def.max_ants = 40
	def.goal_food = 60
	def.time_limit = 180
	def.par_time = 80
	def.par_cards = 9
	def.cards = [Cards.C_CARRYING, Cards.A_WANDER, Cards.A_GO_HOME]
	def.unlocks = [Cards.C_CARRYING, Cards.A_GO_HOME]
	def.preset_locked = (
		RuleLists.grab(0)
		+ RuleLists.drop(1)
		+ RuleLists.rule(W, 3, Cards.NONE, Cards.NONE, Cards.A_WANDER)
	)
	def.solution = RuleLists.rule(W, 2, Cards.C_CARRYING, Cards.NONE, Cards.A_GO_HOME)
	return def


static func _scent() -> ScenarioDef:
	var def: ScenarioDef = _base("scent", 31)
	def.biome = "moss"
	def.nest = Vector2i(80, 46)
	def.food = [Vector3i(16, 14, 4)]
	def.food_per_cell = 6
	def.rock_circles = [Vector3i(48, 40, 5), Vector3i(44, 12, 4), Vector3i(70, 22, 4)]
	def.pebbles = 8
	def.workers = 44
	def.max_ants = 100
	def.brood_cost = 4
	def.goal_food = 70
	def.time_limit = 240
	def.par_time = 160
	def.par_cards = 12
	def.cards = [Cards.C_CARRYING, Cards.C_SMELLS_A, Cards.A_WANDER, Cards.A_FOLLOW_A]
	def.unlocks = [Cards.C_SMELLS_A, Cards.A_FOLLOW_A]
	def.preset_locked = (
		RuleLists.grab(0)
		+ RuleLists.drop(1)
		+ RuleLists.homeward(2)
		+ RuleLists.rule(W, 4, 0, 0, Cards.A_WANDER)
	)
	def.solution = RuleLists.rule(W, 3, Cards.C_SMELLS_A, Cards.NONE, Cards.A_FOLLOW_A)
	def.spare = [W, 3, RuleSet.SLOT_CONDITION_A]
	return def


## All cards are on the board, but Wander sits above the rules that matter.
static func _order() -> ScenarioDef:
	var def: ScenarioDef = _base("order", 41)
	def.biome = "dusk"
	def.nest = Vector2i(16, 14)
	def.food = [Vector3i(76, 14, 3), Vector3i(60, 48, 3)]
	def.food_per_cell = 6
	def.rock_rects = [Rect2i(36, 3, 3, 20), Rect2i(50, 26, 22, 3)]
	def.pebbles = 8
	def.workers = 44
	def.max_ants = 100
	def.brood_cost = 4
	def.goal_food = 110
	def.time_limit = 240
	def.par_time = 150
	def.par_cards = 12
	def.cards = [
		Cards.C_CARRYING,
		Cards.C_SMELLS_A,
		Cards.A_WANDER,
		Cards.A_GO_HOME,
		Cards.A_FOLLOW_A,
		Cards.M_LAY_A
	]
	def.preset_locked = RuleLists.grab(0) + RuleLists.drop(1)
	def.preset_free = (
		RuleLists.rule(W, 2, Cards.NONE, Cards.NONE, Cards.A_WANDER)
		+ RuleLists.homeward(3)
		+ RuleLists.rule(W, 4, Cards.C_SMELLS_A, Cards.NONE, Cards.A_FOLLOW_A)
	)
	def.solution_clears = true
	def.solution = (
		RuleLists.homeward(2)
		+ RuleLists.rule(W, 3, Cards.C_SMELLS_A, Cards.NONE, Cards.A_FOLLOW_A)
		+ RuleLists.rule(W, 4, Cards.NONE, Cards.NONE, Cards.A_WANDER)
	)
	def.spare = [W, 3, RuleSet.SLOT_CONDITION_A, W, 4, RuleSet.SLOT_ACTION]
	return def


## Grab and Drop fire too often: each needs a second condition.
static func _two_ifs() -> ScenarioDef:
	var def: ScenarioDef = _base("twoifs", 51)
	def.biome = "sand"
	def.nest = Vector2i(48, 44)
	def.food = [Vector3i(16, 20, 3), Vector3i(48, 10, 3), Vector3i(80, 20, 3)]
	def.food_per_cell = 9
	def.rock_circles = [Vector3i(32, 32, 4), Vector3i(64, 32, 4)]
	def.pebbles = 10
	def.workers = 44
	def.max_ants = 100
	def.brood_cost = 4
	def.goal_food = 190
	def.time_limit = 240
	def.par_time = 110
	def.par_cards = 12
	def.cards = [
		Cards.C_CARRYING, Cards.C_NOT_CARRYING, Cards.C_SEES_FOOD, Cards.C_AT_NEST, Cards.C_SMELLS_A
	]
	def.unlocks = [Cards.C_NOT_CARRYING, Cards.C_AT_NEST]
	def.preset_locked = (
		RuleLists.rule(W, 0, Cards.C_SEES_FOOD, Cards.NONE, Cards.A_GRAB)
		+ RuleLists.rule(W, 1, Cards.C_CARRYING, Cards.NONE, Cards.A_DROP)
		+ RuleLists.homeward(2)
		+ RuleLists.rule(W, 3, Cards.C_SMELLS_A, Cards.NONE, Cards.A_FOLLOW_A)
		+ RuleLists.rule(W, 4, Cards.NONE, Cards.NONE, Cards.A_WANDER)
	)
	def.solution = [
		W,
		0,
		RuleSet.SLOT_CONDITION_B,
		Cards.C_NOT_CARRYING,
		W,
		1,
		RuleSet.SLOT_CONDITION_B,
		Cards.C_AT_NEST
	]
	def.spare = [W, 0, RuleSet.SLOT_CONDITION_B]
	return def


## Seeds fall all over the meadow. Trails lead to old piles, so a few must keep looking.
static func _restless() -> ScenarioDef:
	var def: ScenarioDef = _base("restless", 57)
	def.biome = "moss"
	def.nest = Vector2i(14, 46)
	def.food = [Vector3i(40, 30, 2), Vector3i(20, 20, 2)]
	def.food_per_cell = 1
	def.regrow_seconds = 5
	def.rock_circles = [Vector3i(44, 30, 4), Vector3i(70, 24, 4), Vector3i(62, 52, 3)]
	def.pebbles = 10
	def.workers = 50
	def.max_ants = 50
	def.goal_food = 380
	def.time_limit = 250
	def.par_time = 225
	def.par_cards = 14
	def.cards = RuleLists.campaign_cards([])
	def.unlocks = [Cards.C_CHANCE]
	def.preset_locked = (
		RuleLists.grab(0)
		+ RuleLists.drop(1)
		+ RuleLists.homeward(2)
		+ RuleLists.rule(W, 4, Cards.C_SMELLS_A, Cards.NONE, Cards.A_FOLLOW_A)
		+ RuleLists.rule(W, 5, Cards.NONE, Cards.NONE, Cards.A_WANDER)
	)
	def.solution = RuleLists.rule(W, 3, Cards.C_CHANCE, Cards.NONE, Cards.A_WANDER)
	return def


static func _highway() -> ScenarioDef:
	var def: ScenarioDef = _base("highway", 22)
	def.biome = "sand"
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
	def.preset_locked = RuleLists.forager(0, false)
	def.solution = PackedInt32Array([W, 2, RuleSet.SLOT_MARKER, Cards.M_LAY_A])
	return def


static func _own_road() -> ScenarioDef:
	var def: ScenarioDef = _base("road", 33)
	def.nest = Vector2i(48, 30)
	def.food = [Vector3i(12, 10, 3), Vector3i(84, 50, 3)]
	def.food_per_cell = 7
	def.rock_rects = [Rect2i(26, 3, 3, 30), Rect2i(66, 26, 3, 31)]
	def.rock_circles = [Vector3i(40, 46, 3), Vector3i(58, 12, 3)]
	def.pebbles = 8
	def.workers = 40
	def.max_ants = 100
	def.brood_cost = 4
	def.goal_food = 100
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
	def.unlocks = [Cards.C_SEES_FOOD, Cards.A_GRAB, Cards.A_DROP]
	def.preset_locked = RuleLists.grab(0) + RuleLists.drop(1)
	def.solution = (
		RuleLists.rule(W, 2, Cards.C_CARRYING, Cards.NONE, Cards.A_GO_HOME, Cards.M_LAY_A)
		+ RuleLists.rule(W, 3, Cards.C_SMELLS_A, Cards.NONE, Cards.A_FOLLOW_A)
		+ RuleLists.rule(W, 4, Cards.NONE, Cards.NONE, Cards.A_WANDER)
	)
	def.spare = [W, 3, RuleSet.SLOT_CONDITION_A, W, 4, RuleSet.SLOT_ACTION]
	return def


static func _from_scratch() -> ScenarioDef:
	var def: ScenarioDef = _base("scratch", 44)
	def.biome = "dusk"
	def.nest = Vector2i(48, 30)
	def.food = [Vector3i(12, 12, 2), Vector3i(84, 12, 2), Vector3i(12, 48, 2), Vector3i(84, 48, 2)]
	def.food_per_cell = 12
	def.rock_circles = [Vector3i(30, 30, 4), Vector3i(66, 30, 4), Vector3i(48, 12, 3)]
	def.pebbles = 12
	def.workers = 50
	def.max_ants = 140
	def.brood_cost = 4
	def.goal_food = 320
	def.time_limit = 300
	def.par_time = 150
	def.par_cards = 12
	def.cards = RuleLists.campaign_cards([])
	def.solution = RuleLists.forager(0, true)
	def.spare = [W, 0, RuleSet.SLOT_CONDITION_B, W, 3, RuleSet.SLOT_CONDITION_A]
	def.spare.append_array([W, 4, RuleSet.SLOT_ACTION])
	return def


static func _beetle_road() -> ScenarioDef:
	var def: ScenarioDef = _base("beetles", 55)
	def.biome = "autumn"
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
	def.cards = RuleLists.campaign_cards([Cards.C_SEES_ENEMY, Cards.A_ATTACK])
	# The next scenario teaches this one.
	def.cards.remove_at(def.cards.find(Cards.C_CHANCE))
	def.unlocks = [Cards.C_SEES_ENEMY, Cards.A_ATTACK]
	def.preset_free = (
		RuleLists.forager(0, true)
		+ RuleLists.rule(S, 1, Cards.C_SMELLS_A, Cards.NONE, Cards.A_FOLLOW_A)
		+ RuleLists.rule(S, 2, Cards.NONE, Cards.NONE, Cards.A_WANDER)
	)
	def.solution = RuleLists.rule(S, 0, Cards.C_SEES_ENEMY, Cards.NONE, Cards.A_ATTACK)
	def.spare = [W, 3, RuleSet.SLOT_CONDITION_A, W, 4, RuleSet.SLOT_ACTION]
	def.spare.append_array([S, 1, RuleSet.SLOT_CONDITION_A, S, 2, RuleSet.SLOT_ACTION])
	return def


static func _alarm() -> ScenarioDef:
	var def: ScenarioDef = _base("alarm", 66)
	def.biome = "dusk"
	def.nest = Vector2i(48, 30)
	def.food = [Vector3i(12, 12, 3), Vector3i(84, 48, 3)]
	def.food_per_cell = 9
	def.rock_circles = [Vector3i(30, 34, 4), Vector3i(66, 24, 4), Vector3i(48, 10, 3)]
	def.pebbles = 8
	def.workers = 50
	def.soldiers = 16
	def.max_ants = 120
	def.brood_cost = 5
	def.start_stock = 10
	def.goal_food = 200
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
	def.cards = RuleLists.campaign_cards(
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
		RuleLists.forager(1, true)
		+ RuleLists.rule(S, 0, Cards.C_SEES_ENEMY, Cards.NONE, Cards.A_ATTACK)
		+ RuleLists.rule(S, 1, Cards.C_SMELLS_B, Cards.NONE, Cards.A_FOLLOW_B)
		+ RuleLists.rule(S, 2, Cards.NONE, Cards.NONE, Cards.A_WANDER)
	)
	def.solution = RuleLists.rule(W, 0, Cards.C_SEES_ENEMY, Cards.NONE, Cards.A_FLEE, Cards.M_LAY_B)
	def.spare = [W, 4, RuleSet.SLOT_CONDITION_A, W, 5, RuleSet.SLOT_ACTION]
	def.spare.append_array([W, 0, RuleSet.SLOT_MARKER, S, 0, RuleSet.SLOT_CONDITION_A])
	def.spare.append_array([S, 1, RuleSet.SLOT_CONDITION_A, S, 1, RuleSet.SLOT_ACTION])
	def.spare.append_array([S, 2, RuleSet.SLOT_ACTION])
	return def


static func _long_haul() -> ScenarioDef:
	var def: ScenarioDef = _base("haul", 77)
	def.biome = "sand"
	def.nest = Vector2i(12, 30)
	def.food = [Vector3i(84, 12, 3), Vector3i(84, 48, 3)]
	def.food_per_cell = 9
	def.rock_rects = [Rect2i(42, 16, 3, 28)]
	def.pebbles = 10
	def.workers = 60
	def.max_ants = 60
	def.start_stock = 40
	def.energy_seconds = 90
	def.hunger = true
	def.goal_food = 140
	def.max_deaths = 5
	def.time_limit = 330
	def.par_time = 210
	def.par_cards = 14
	def.cards = RuleLists.campaign_cards([Cards.C_HUNGRY, Cards.C_STOCK_LOW])
	def.unlocks = [Cards.C_HUNGRY, Cards.C_STOCK_LOW]
	def.preset_free = RuleLists.forager(1, true)
	def.solution = RuleLists.rule(W, 0, Cards.C_HUNGRY, Cards.NONE, Cards.A_GO_HOME)
	def.spare = [W, 4, RuleSet.SLOT_CONDITION_A, W, 5, RuleSet.SLOT_ACTION]
	def.spare.append_array([W, 1, RuleSet.SLOT_CONDITION_B])
	return def


static func _storm_season() -> ScenarioDef:
	var def: ScenarioDef = _base("storm", 88)
	def.biome = "river"
	def.nest = Vector2i(14, 30)
	def.food = [Vector3i(68, 16, 3), Vector3i(70, 44, 3)]
	def.food_per_cell = 10
	def.flood_rects = [Rect2i(34, 3, 13, 54)]
	def.rock_circles = [Vector3i(26, 14, 3), Vector3i(26, 46, 3), Vector3i(60, 30, 3)]
	def.pebbles = 6
	def.workers = 60
	def.soldiers = 12
	def.max_ants = 72
	def.flood_period = 70
	def.flood_duration = 8
	def.goal_food = 200
	def.max_deaths = 3
	def.time_limit = 360
	def.par_time = 240
	def.par_cards = 19
	def.uses_soldiers = true
	def.enemies = [
		Vector4i(95, ScenarioDef.ENEMY_RAIDER, 8, 6),
		Vector4i(97, ScenarioDef.ENEMY_RAIDER, 8, 54),
		Vector4i(170, ScenarioDef.ENEMY_RAIDER, 22, 6),
	]
	def.cards = (
		RuleLists
		. campaign_cards(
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
	)
	def.unlocks = [Cards.C_STORM, Cards.C_SMELLS_C, Cards.A_FOLLOW_C, Cards.M_LAY_C]
	def.preset_free = (
		RuleLists.forager(1, true)
		+ RuleLists.rule(S, 0, Cards.C_SEES_ENEMY, Cards.NONE, Cards.A_ATTACK)
	)
	def.solution = RuleLists.rule(W, 0, Cards.C_STORM, Cards.NONE, Cards.A_GO_HOME)
	def.spare = [W, 4, RuleSet.SLOT_CONDITION_A, W, 5, RuleSet.SLOT_ACTION]
	def.spare.append_array([W, 1, RuleSet.SLOT_CONDITION_B])
	return def
