class_name CampaignEarly
extends RefCounted
## Chapters 1 to 3: the leaf litter, where every scenario teaches one card, the moss meadow,
## where the board starts empty, and the dark wood with its first enemies.

const W: int = RuleSet.WORKER
const S: int = RuleSet.SOLDIER


static func crumbs() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("crumbs", 11)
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


static func homeward() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("homeward", 21)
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


static func highway() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("highway", 22)
	def.biome = "loam"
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
	def.par_time = 170
	def.par_cards = 12
	def.par_losses = 0
	def.cards = [Cards.M_LAY_A, Cards.A_WANDER]
	def.unlocks = [Cards.M_LAY_A]
	def.preset_locked = RuleLists.forager(0, false)
	def.solution = PackedInt32Array([W, 2, RuleSet.SLOT_MARKER, Cards.M_LAY_A])
	return def


static func scent() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("scent", 31)
	def.biome = "autumn"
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
	def.par_losses = 0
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


static func order() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("order", 41)
	def.biome = "loam"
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
	def.par_time = 135
	def.par_cards = 12
	def.par_losses = 0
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
	def.spare = [W, 3, RuleSet.SLOT_CONDITION_A]
	return def


static func two_ifs() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("twoifs", 51)
	def.biome = "moss"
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
	def.par_time = 90
	def.par_cards = 12
	def.par_losses = 0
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


static func road() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("road", 33)
	def.biome = "moss"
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
	def.par_time = 140
	def.par_cards = 12
	def.par_losses = 0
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
	def.spare = [W, 3, RuleSet.SLOT_CONDITION_A]
	return def


static func scratch() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("scratch", 44)
	def.biome = "moss"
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
	def.par_time = 115
	def.par_cards = 12
	def.par_losses = 0
	def.cards = RuleLists.campaign_cards([])
	def.solution = RuleLists.forager(0, true)
	def.spare = [
		W,
		3,
		RuleSet.SLOT_CONDITION_A,
		W,
		0,
		RuleSet.SLOT_CONDITION_B,
	]
	return def


static func restless() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("restless", 57)
	def.biome = "moss"
	def.nest = Vector2i(14, 46)
	def.food = [Vector3i(40, 30, 2), Vector3i(20, 20, 2)]
	def.food_per_cell = 1
	def.regrow_seconds = 5
	def.rock_circles = [Vector3i(44, 30, 4), Vector3i(70, 24, 4), Vector3i(62, 52, 3)]
	def.pebbles = 10
	def.workers = 50
	def.max_ants = 50
	def.goal_food = 290
	def.time_limit = 250
	def.par_time = 225
	def.par_cards = 8
	def.card_limit = 8
	def.spare = [W, 2, RuleSet.SLOT_CONDITION_A]
	def.par_losses = 0
	def.cards = RuleLists.campaign_cards([])
	def.unlocks = []
	def.preset_locked = PackedInt32Array()
	def.solution = (
		RuleLists.rule(W, 0, Cards.C_CARRYING, Cards.C_AT_NEST, Cards.A_DROP)
		+ RuleLists.rule(W, 1, Cards.C_CARRYING, Cards.NONE, Cards.A_GO_HOME)
		+ RuleLists.rule(W, 2, Cards.C_SEES_FOOD, Cards.NONE, Cards.A_GRAB)
		+ RuleLists.rule(W, 3, Cards.NONE, Cards.NONE, Cards.A_WANDER)
	)
	return def


## There is no Go home card. Ants that walk out have to mark the way back themselves.
static func breadcrumbs() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("breadcrumbs", 61)
	def.biome = "moss"
	def.nest = Vector2i(30, 32)
	def.food = [Vector3i(62, 18, 3), Vector3i(60, 46, 3), Vector3i(12, 14, 2)]
	def.food_per_cell = 9
	def.rock_circles = [Vector3i(46, 30, 4)]
	def.pebbles = 8
	def.workers = 70
	def.max_ants = 110
	def.brood_cost = 4
	def.goal_food = 100
	def.time_limit = 300
	def.par_time = 225
	def.par_cards = 13
	def.par_losses = 0
	def.spare = [
		W,
		3,
		RuleSet.SLOT_ACTION,
		W,
		2,
		RuleSet.SLOT_MARKER,
	]
	def.cards = RuleLists.campaign_cards([Cards.C_SMELLS_B, Cards.A_FOLLOW_B, Cards.M_LAY_B])
	def.cards.remove_at(def.cards.find(Cards.A_GO_HOME))
	def.unlocks = [Cards.C_SMELLS_B, Cards.A_FOLLOW_B, Cards.M_LAY_B]
	def.solution = (
		RuleLists.grab(0)
		+ RuleLists.drop(1)
		+ RuleLists.rule(W, 2, Cards.C_CARRYING, Cards.NONE, Cards.A_FOLLOW_B, Cards.M_LAY_A)
		+ RuleLists.rule(W, 3, Cards.C_SMELLS_A, Cards.NONE, Cards.A_FOLLOW_A)
		+ RuleLists.rule(W, 4, Cards.NONE, Cards.NONE, Cards.A_WANDER, Cards.M_LAY_B)
	)
	return def


static func beetles() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("beetles", 55)
	def.biome = "dusk"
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
	def.par_time = 160
	def.par_cards = 17
	def.uses_soldiers = true
	def.enemies = [
		Vector4i(0, ScenarioDef.ENEMY_BEETLE, 43, 30),
		Vector4i(0, ScenarioDef.ENEMY_BEETLE, 64, 30),
	]
	def.par_losses = 6
	def.cards = RuleLists.campaign_cards([Cards.C_SEES_ENEMY, Cards.A_ATTACK])
	def.unlocks = [Cards.C_SEES_ENEMY, Cards.A_ATTACK]
	def.solution = (
		RuleLists.rule(S, 0, Cards.C_SEES_ENEMY, Cards.NONE, Cards.A_ATTACK)
		+ RuleLists.forager(0, true)
		+ RuleLists.rule(S, 1, Cards.C_SMELLS_A, Cards.NONE, Cards.A_FOLLOW_A)
		+ RuleLists.rule(S, 2, Cards.NONE, Cards.NONE, Cards.A_WANDER)
	)
	def.spare = [
		W,
		3,
		RuleSet.SLOT_CONDITION_A,
		W,
		0,
		RuleSet.SLOT_CONDITION_B,
		S,
		1,
		RuleSet.SLOT_ACTION,
		S,
		0,
		RuleSet.SLOT_CONDITION_A,
	]
	return def


static func alarm() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("alarm", 66)
	def.biome = "dusk"
	def.nest = Vector2i(48, 30)
	def.food = [Vector3i(12, 12, 3), Vector3i(84, 48, 3)]
	def.food_per_cell = 12
	def.rock_circles = [Vector3i(30, 34, 4), Vector3i(66, 24, 4), Vector3i(48, 10, 3)]
	def.pebbles = 8
	def.workers = 50
	def.soldiers = 16
	def.max_ants = 120
	def.brood_cost = 5
	def.start_stock = 10
	def.goal_food = 300
	def.max_deaths = 25
	def.time_limit = 300
	def.par_time = 155
	def.par_cards = 20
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
	def.par_losses = 5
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
	def.unlocks = [Cards.A_FLEE]
	def.solution = (
		RuleLists.rule(W, 0, Cards.C_SEES_ENEMY, Cards.NONE, Cards.A_FLEE, Cards.M_LAY_B)
		+ RuleLists.forager(1, true)
		+ RuleLists.rule(S, 0, Cards.C_SEES_ENEMY, Cards.NONE, Cards.A_ATTACK)
		+ RuleLists.rule(S, 1, Cards.C_SMELLS_B, Cards.NONE, Cards.A_FOLLOW_B)
		+ RuleLists.rule(S, 2, Cards.NONE, Cards.NONE, Cards.A_WANDER)
	)
	def.spare = [
		W,
		4,
		RuleSet.SLOT_CONDITION_A,
		W,
		1,
		RuleSet.SLOT_CONDITION_B,
		W,
		0,
		RuleSet.SLOT_MARKER,
		S,
		2,
		RuleSet.SLOT_ACTION,
		S,
		1,
		RuleSet.SLOT_CONDITION_A,
		S,
		1,
		RuleSet.SLOT_ACTION,
		S,
		0,
		RuleSet.SLOT_CONDITION_A,
	]
	return def


## Raiders come from every side. Soldiers that chase them leave the door open.
static func gate() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("gate", 71)
	def.biome = "dusk"
	def.nest = Vector2i(48, 30)
	def.food = [Vector3i(26, 16, 3), Vector3i(70, 44, 3), Vector3i(72, 14, 2)]
	def.food_per_cell = 7
	def.rock_circles = [Vector3i(36, 34, 3), Vector3i(60, 26, 3)]
	def.pebbles = 8
	def.workers = 50
	def.soldiers = 14
	def.max_ants = 110
	def.brood_cost = 5
	def.start_stock = 30
	def.goal_food = 400
	def.time_limit = 270
	def.par_time = 165
	def.par_cards = 20
	def.uses_soldiers = true
	def.enemies = [
		Vector4i(10, ScenarioDef.ENEMY_STAG, 88, 30),
		Vector4i(50, ScenarioDef.ENEMY_STAG, 48, 6),
		Vector4i(90, ScenarioDef.ENEMY_STAG, 6, 50),
		Vector4i(94, ScenarioDef.ENEMY_STAG, 6, 12),
		Vector4i(130, ScenarioDef.ENEMY_STAG, 88, 8),
	]
	def.max_deaths = 30
	def.goal_kills = 5
	def.par_losses = 2
	def.spare = [
		W,
		0,
		RuleSet.SLOT_MARKER,
		S,
		2,
		RuleSet.SLOT_ACTION,
		S,
		0,
		RuleSet.SLOT_ACTION,
	]
	def.cards = RuleLists.war_cards([Cards.C_HURT])
	def.unlocks = [Cards.C_HURT]
	def.solution = (
		RuleLists.rule(W, 0, Cards.C_SEES_ENEMY, Cards.NONE, Cards.A_FLEE, Cards.M_LAY_B)
		+ RuleLists.forager(1, true)
		+ RuleLists.rule(S, 0, Cards.C_HURT, Cards.NONE, Cards.A_GO_HOME)
		+ RuleLists.rule(S, 1, Cards.C_SEES_ENEMY, Cards.NONE, Cards.A_ATTACK)
		+ RuleLists.rule(S, 2, Cards.NONE, Cards.NONE, Cards.A_FOLLOW_A)
	)
	return def


## Spiders kill a worker with one bite. Soldiers survive if they rest in time.
static func spider() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("spider", 81)
	def.biome = "dusk"
	def.nest = Vector2i(14, 30)
	def.food = [Vector3i(82, 14, 3), Vector3i(82, 46, 3), Vector3i(30, 48, 1)]
	def.food_per_cell = 7
	def.rock_rects = [Rect2i(44, 3, 4, 16), Rect2i(44, 26, 4, 9), Rect2i(44, 42, 4, 15)]
	def.pebbles = 7
	def.workers = 50
	def.soldiers = 22
	def.max_ants = 120
	def.brood_cost = 4
	def.goal_food = 90
	def.goal_kills = 2
	def.max_deaths = 24
	def.time_limit = 330
	def.par_time = 195
	def.par_cards = 18
	def.uses_soldiers = true
	def.enemies = [
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 48, 22),
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 48, 38),
	]
	def.par_losses = 9
	def.cards = RuleLists.war_cards([Cards.C_HURT])
	def.unlocks = []
	def.solution = (
		RuleLists.rule(W, 0, Cards.C_SEES_ENEMY, Cards.NONE, Cards.A_FLEE)
		+ RuleLists.grab(1)
		+ RuleLists.drop(2)
		+ RuleLists.homeward(3)
		+ RuleLists.rule(W, 4, Cards.NONE, Cards.NONE, Cards.A_FOLLOW_A)
		+ RuleLists.rule(S, 0, Cards.C_HURT, Cards.NONE, Cards.A_GO_HOME)
		+ RuleLists.rule(S, 1, Cards.C_SEES_ENEMY, Cards.NONE, Cards.A_ATTACK)
		+ RuleLists.rule(S, 2, Cards.NONE, Cards.NONE, Cards.A_WANDER)
	)
	return def
