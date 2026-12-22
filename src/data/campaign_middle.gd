class_name CampaignMiddle
extends RefCounted
## Chapters 4 and 5: the dry bank with hunger and traps, and the river with clay and water.

const W: int = RuleSet.WORKER
const S: int = RuleSet.SOLDIER


static func haul() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("haul", 77)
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
	def.par_time = 170
	def.par_cards = 14
	def.par_losses = 0
	def.cards = RuleLists.campaign_cards([Cards.C_HUNGRY, Cards.C_STOCK_LOW])
	def.unlocks = [Cards.C_HUNGRY, Cards.C_STOCK_LOW]
	def.solution = (
		RuleLists.rule(W, 0, Cards.C_HUNGRY, Cards.NONE, Cards.A_GO_HOME)
		+ RuleLists.forager(1, true)
	)
	def.spare = [W, 4, RuleSet.SLOT_CONDITION_A]
	return def


## Antlions wait between the nest and the food. Nobody can fight them here.
static func pits() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("pits", 91)
	def.biome = "sand"
	def.nest = Vector2i(14, 30)
	def.food = [Vector3i(76, 18, 3), Vector3i(76, 44, 3)]
	def.food_per_cell = 9
	def.pebbles = 9
	def.workers = 60
	def.max_ants = 110
	def.brood_cost = 4
	def.goal_food = 100
	def.max_deaths = 14
	def.time_limit = 360
	def.par_time = 240
	def.par_cards = 14
	def.enemies = [
		Vector4i(0, ScenarioDef.ENEMY_ANTLION, 36, 19),
		Vector4i(0, ScenarioDef.ENEMY_ANTLION, 36, 41),
		Vector4i(0, ScenarioDef.ENEMY_ANTLION, 54, 30),
		Vector4i(0, ScenarioDef.ENEMY_ANTLION, 58, 9),
		Vector4i(0, ScenarioDef.ENEMY_ANTLION, 58, 51),
	]
	def.par_losses = 0
	def.spare = [
		W,
		4,
		RuleSet.SLOT_CONDITION_A,
		W,
		1,
		RuleSet.SLOT_CONDITION_B,
	]
	def.cards = RuleLists.campaign_cards(
		[Cards.C_SEES_ENEMY, Cards.A_FLEE, Cards.C_SMELLS_B, Cards.A_FOLLOW_B, Cards.M_LAY_B]
	)
	def.solution = (
		RuleLists.rule(W, 0, Cards.C_SEES_ENEMY, Cards.NONE, Cards.A_FLEE)
		+ RuleLists.forager(1, true)
	)
	return def


## Plenty of food close by, death everywhere else: ants need a leash.
static func leash() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("leash", 101)
	def.biome = "sand"
	def.nest = Vector2i(48, 30)
	def.food = [Vector3i(34, 22, 2), Vector3i(62, 22, 2), Vector3i(34, 40, 2), Vector3i(62, 40, 2)]
	def.food_per_cell = 10
	def.pebbles = 8
	def.workers = 32
	def.max_ants = 32
	def.goal_food = 380
	def.max_deaths = 2
	def.time_limit = 240
	def.par_time = 90
	def.par_cards = 14
	def.enemies = [
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 14, 16),
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 82, 16),
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 14, 44),
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 82, 44),
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 30, 7),
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 66, 53),
	]
	def.par_losses = 0
	def.spare = [
		W,
		4,
		RuleSet.SLOT_CONDITION_A,
		W,
		4,
		RuleSet.SLOT_ACTION,
		W,
		3,
		RuleSet.SLOT_MARKER,
		W,
		1,
		RuleSet.SLOT_CONDITION_B,
	]
	def.cards = RuleLists.campaign_cards([Cards.C_FAR])
	def.unlocks = [Cards.C_FAR]
	def.solution = (
		RuleLists.rule(W, 0, Cards.C_FAR, Cards.NONE, Cards.A_GO_HOME) + RuleLists.forager(1, true)
	)
	return def


## Seeds drop here and there and are gone at once. Some ants must never stop looking.
static func scouts() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("scouts", 111)
	def.biome = "sand"
	def.nest = Vector2i(16, 16)
	def.food = [Vector3i(54, 34, 4)]
	def.food_per_cell = 8
	def.regrow_seconds = 0
	def.rock_circles = [Vector3i(50, 20, 4), Vector3i(30, 48, 3)]
	def.pebbles = 12
	def.workers = 66
	def.max_ants = 66
	def.start_stock = 0
	def.hunger = false
	def.energy_seconds = 80
	def.goal_food = 170
	def.max_deaths = 13
	def.time_limit = 300
	def.par_time = 185
	def.par_cards = 13
	def.enemies = [
		Vector4i(0, ScenarioDef.ENEMY_ANTLION, 42, 9),
		Vector4i(0, ScenarioDef.ENEMY_ANTLION, 68, 20),
		Vector4i(0, ScenarioDef.ENEMY_ANTLION, 26, 44),
		Vector4i(0, ScenarioDef.ENEMY_ANTLION, 48, 53),
	]
	def.par_losses = 7
	def.cards = RuleLists.campaign_cards(
		[Cards.C_SEES_ENEMY, Cards.C_FAR, Cards.C_SCOUT, Cards.C_CHANCE]
	)
	def.unlocks = [Cards.C_SCOUT, Cards.C_CHANCE]
	def.solution = (
		RuleLists.grab(0)
		+ RuleLists.drop(1)
		+ RuleLists.homeward(2)
		+ RuleLists.rule(W, 3, Cards.C_SMELLS_A, Cards.NONE, Cards.A_FOLLOW_A)
		+ RuleLists.rule(W, 4, Cards.C_SCOUT, Cards.NONE, Cards.A_WANDER)
	)
	return def


## A clay wall around the nest. The food inside is soon gone.
static func clay() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("clay", 121)
	def.biome = "river"
	def.nest = Vector2i(20, 30)
	def.food = [Vector3i(32, 18, 1), Vector3i(76, 14, 3), Vector3i(78, 46, 3)]
	def.food_per_cell = 9
	def.clay_rects = [Rect2i(40, 3, 6, 54)]
	def.rock_circles = [Vector3i(60, 30, 4)]
	def.pebbles = 8
	def.workers = 50
	def.max_ants = 110
	def.brood_cost = 4
	def.goal_food = 130
	def.time_limit = 300
	def.par_time = 135
	def.par_cards = 14
	def.par_losses = 0
	def.spare = [
		W,
		4,
		RuleSet.SLOT_CONDITION_A,
		W,
		0,
		RuleSet.SLOT_CONDITION_B,
	]
	def.cards = RuleLists.campaign_cards([Cards.C_BARRIER, Cards.A_DIG, Cards.C_SCOUT])
	def.unlocks = [Cards.C_BARRIER, Cards.A_DIG]
	def.solution = (
		RuleLists.grab(0)
		+ RuleLists.drop(1)
		+ RuleLists.homeward(2)
		+ RuleLists.rule(W, 3, Cards.C_BARRIER, Cards.NONE, Cards.A_DIG)
		+ RuleLists.rule(W, 4, Cards.C_SMELLS_A, Cards.NONE, Cards.A_FOLLOW_A)
		+ RuleLists.rule(W, 5, Cards.NONE, Cards.NONE, Cards.A_WANDER)
	)
	return def


## A stream cuts the map in two. A bridge is made of ants, and those never come home.
static func bridge() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("bridge", 131)
	def.biome = "river"
	def.nest = Vector2i(18, 30)
	def.food = [Vector3i(74, 16, 3), Vector3i(74, 44, 3)]
	def.food_per_cell = 9
	def.stream_rects = [Rect2i(42, 3, 3, 54)]
	def.rock_circles = [Vector3i(30, 14, 3), Vector3i(58, 30, 3)]
	def.pebbles = 8
	def.workers = 80
	def.max_ants = 80
	def.goal_food = 150
	def.time_limit = 300
	def.par_time = 200
	def.par_cards = 15
	def.par_losses = 11
	def.spare = [
		W,
		4,
		RuleSet.SLOT_CONDITION_A,
		W,
		3,
		RuleSet.SLOT_CONDITION_B,
		W,
		0,
		RuleSet.SLOT_CONDITION_B,
	]
	def.cards = RuleLists.campaign_cards(
		[Cards.C_BARRIER, Cards.A_DIG, Cards.C_SCOUT, Cards.A_BRIDGE]
	)
	def.unlocks = [Cards.A_BRIDGE]
	def.solution = (
		RuleLists.grab(0)
		+ RuleLists.drop(1)
		+ RuleLists.homeward(2)
		+ RuleLists.rule(W, 3, Cards.C_BARRIER, Cards.C_SCOUT, Cards.A_BRIDGE)
		+ RuleLists.rule(W, 4, Cards.C_SMELLS_A, Cards.NONE, Cards.A_FOLLOW_A)
		+ RuleLists.rule(W, 5, Cards.NONE, Cards.NONE, Cards.A_WANDER)
	)
	return def


static func storm() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("storm", 88)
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
	def.par_time = 205
	def.par_cards = 16
	def.uses_soldiers = true
	def.enemies = [
		Vector4i(95, ScenarioDef.ENEMY_RAIDER, 8, 6),
		Vector4i(97, ScenarioDef.ENEMY_RAIDER, 8, 54),
		Vector4i(170, ScenarioDef.ENEMY_RAIDER, 22, 6),
	]
	def.par_losses = 0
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
	def.solution = (
		RuleLists.rule(W, 0, Cards.C_STORM, Cards.NONE, Cards.A_GO_HOME)
		+ RuleLists.forager(1, true)
		+ RuleLists.rule(S, 0, Cards.C_SEES_ENEMY, Cards.NONE, Cards.A_ATTACK)
	)
	def.spare = [
		W,
		4,
		RuleSet.SLOT_CONDITION_A,
		W,
		1,
		RuleSet.SLOT_CONDITION_B,
	]
	return def


## Water around one pile, clay around the other, and only six rules for all of it.
static func island() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("island", 141)
	def.biome = "river"
	def.nest = Vector2i(14, 30)
	def.food = [Vector3i(56, 15, 3), Vector3i(80, 42, 3)]
	def.food_per_cell = 6
	def.stream_rects = [Rect2i(42, 3, 2, 24), Rect2i(68, 3, 2, 24), Rect2i(42, 25, 28, 2)]
	def.clay_rects = [Rect2i(60, 27, 5, 30)]
	def.pebbles = 6
	def.workers = 80
	def.max_ants = 120
	def.brood_cost = 4
	def.goal_food = 230
	def.time_limit = 330
	def.par_time = 215
	def.par_cards = 15
	def.par_losses = 9
	def.spare = [
		W,
		3,
		RuleSet.SLOT_CONDITION_A,
		W,
		0,
		RuleSet.SLOT_CONDITION_B,
	]
	def.cards = RuleLists.campaign_cards(
		[
			Cards.C_BARRIER,
			Cards.A_DIG,
			Cards.C_SCOUT,
			Cards.A_BRIDGE,
			Cards.C_FAR,
			Cards.C_SMELLS_B,
			Cards.A_FOLLOW_B,
			Cards.M_LAY_B
		]
	)
	def.solution = (
		RuleLists.grab(0)
		+ RuleLists.drop(1)
		+ RuleLists.homeward(2)
		+ RuleLists.rule(W, 3, Cards.C_BARRIER, Cards.C_SCOUT, Cards.A_BRIDGE)
		+ RuleLists.rule(W, 4, Cards.C_BARRIER, Cards.NONE, Cards.A_DIG)
		+ RuleLists.rule(W, 5, Cards.NONE, Cards.NONE, Cards.A_FOLLOW_A)
	)
	return def

## Every minute the frost comes. Who is too far out when it does will not make it home.
