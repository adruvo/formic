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
	def.par_time = 160
	def.par_cards = 14
	def.par_losses = 0
	def.cards = RuleLists.campaign_cards([Cards.C_HUNGRY, Cards.C_STOCK_LOW])
	def.unlocks = [Cards.C_HUNGRY]
	def.solution = (
		RuleLists
		. program(
			W,
			"""
		hungry go_home
		sees_food not_carrying grab
		carrying at_nest drop
		carrying go_home lay_a
		smells_a follow_a
		wander
		"""
		)
	)
	def.other = (
		RuleLists
		. program(
			W,
			"""
		hungry go_home
		sees_food not_carrying grab
		carrying at_nest drop
		carrying go_home lay_a
		stock_low go_home
		follow_a
		"""
		)
	)
	return def


## A row of antlion pits with narrow gaps. An ant that turns around at the sight of a pit never
## gets through, one that ignores them dies. Where there is a road, the nose must come first.
static func pits() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("pits", 91)
	def.biome = "sand"
	def.nest = Vector2i(14, 30)
	def.food = [Vector3i(76, 22, 3), Vector3i(76, 38, 3)]
	def.food_per_cell = 9
	def.pebbles = 0
	def.workers = 80
	def.max_ants = 80
	def.goal_food = 120
	def.max_deaths = 14
	def.time_limit = 400
	def.par_time = 170
	def.par_cards = 14
	def.enemies = [
		Vector4i(0, ScenarioDef.ENEMY_ANTLION, 46, 13),
		Vector4i(0, ScenarioDef.ENEMY_ANTLION, 46, 21),
		Vector4i(0, ScenarioDef.ENEMY_ANTLION, 46, 29),
		Vector4i(0, ScenarioDef.ENEMY_ANTLION, 46, 37),
		Vector4i(0, ScenarioDef.ENEMY_ANTLION, 46, 45),
	]
	def.par_losses = 3
	def.cards = RuleLists.campaign_cards(
		[Cards.C_SEES_ENEMY, Cards.A_FLEE, Cards.C_SMELLS_B, Cards.A_FOLLOW_B, Cards.M_LAY_B]
	)
	def.solution = (
		RuleLists
		. program(
			W,
			"""
		sees_food not_carrying grab
		carrying at_nest drop
		carrying go_home lay_a
		smells_a follow_a
		sees_enemy flee
		wander
		"""
		)
	)
	# A pit in sight means go home and try again. Slower, and nobody turns in circles.
	def.other = (
		RuleLists
		. program(
			W,
			"""
		sees_food not_carrying grab
		carrying at_nest drop
		carrying go_home lay_a
		smells_a follow_a
		sees_enemy go_home
		wander
		"""
		)
	)
	return def


## Plenty of food close by, death everywhere else, and no trail to hold on to.
static func leash() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("leash", 101)
	def.biome = "sand"
	def.nest = Vector2i(48, 30)
	def.food = [Vector3i(31, 20, 2), Vector3i(65, 20, 2), Vector3i(31, 42, 2), Vector3i(65, 42, 2)]
	def.food_per_cell = 8
	def.pebbles = 8
	def.workers = 40
	def.max_ants = 40
	def.goal_food = 380
	def.max_deaths = 2
	def.time_limit = 300
	def.par_time = 195
	def.par_cards = 11
	def.par_losses = 0
	def.enemies = [
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 12, 9),
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 12, 23),
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 12, 37),
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 12, 51),
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 84, 9),
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 84, 23),
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 84, 37),
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 84, 51),
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 30, 5),
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 66, 5),
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 30, 54),
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 66, 54),
	]
	def.cards = RuleLists.campaign_cards([Cards.C_FAR])
	def.unlocks = [Cards.C_FAR]
	def.solution = (
		RuleLists
		. program(
			W,
			"""
		far go_home
		sees_food not_carrying grab
		carrying at_nest drop
		carrying go_home
		wander
		"""
		)
	)
	def.other = (
		RuleLists
		. program(
			W,
			"""
		far go_home
		sees_food not_carrying grab
		carrying at_nest drop
		carrying go_home lay_a
		smells_a follow_a
		wander
		"""
		)
	)
	return def


## Every search costs lives, so only the scouts look for food and the others wait at home.
static func scouts() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("scouts", 111)
	def.biome = "sand"
	def.nest = Vector2i(16, 16)
	def.food = [Vector3i(50, 32, 4)]
	def.food_per_cell = 8
	def.rock_circles = [Vector3i(50, 20, 4), Vector3i(30, 48, 3)]
	def.pebbles = 12
	def.workers = 84
	def.max_ants = 84
	def.goal_food = 260
	def.max_deaths = 18
	def.time_limit = 300
	def.par_time = 160
	def.par_cards = 13
	def.enemies = [
		Vector4i(0, ScenarioDef.ENEMY_ANTLION, 42, 9),
		Vector4i(0, ScenarioDef.ENEMY_ANTLION, 68, 20),
		Vector4i(0, ScenarioDef.ENEMY_ANTLION, 26, 44),
		Vector4i(0, ScenarioDef.ENEMY_ANTLION, 48, 53),
		Vector4i(0, ScenarioDef.ENEMY_ANTLION, 74, 32),
		Vector4i(0, ScenarioDef.ENEMY_ANTLION, 20, 36),
	]
	def.par_losses = 8
	def.cards = RuleLists.campaign_cards([Cards.C_FAR, Cards.C_SCOUT, Cards.C_CHANCE])
	def.unlocks = [Cards.C_SCOUT, Cards.C_CHANCE]
	def.solution = (
		RuleLists
		. program(
			W,
			"""
		sees_food not_carrying grab
		carrying at_nest drop
		carrying go_home lay_a
		smells_a follow_a
		scout wander
		"""
		)
	)
	# Who is not a scout waits at home, right where the trail begins.
	def.other = (
		RuleLists
		. program(
			W,
			"""
		sees_food not_carrying grab
		carrying at_nest drop
		carrying go_home lay_a
		smells_a follow_a
		scout wander
		go_home
		"""
		)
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
	def.cards = RuleLists.campaign_cards([Cards.C_BARRIER, Cards.A_DIG, Cards.C_SCOUT])
	def.unlocks = [Cards.C_BARRIER, Cards.A_DIG]
	def.solution = (
		RuleLists
		. program(
			W,
			"""
		sees_food not_carrying grab
		carrying at_nest drop
		carrying go_home lay_a
		barrier dig
		smells_a follow_a
		wander
		"""
		)
	)
	def.other = (
		RuleLists
		. program(
			W,
			"""
		sees_food not_carrying grab
		carrying at_nest drop
		carrying go_home lay_a
		barrier scout dig
		follow_a
		"""
		)
	)
	return def


## A stream cuts the map in two. A bridge is made of ants, and those never come home.
static func bridge() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("bridge", 131)
	def.biome = "river"
	def.nest = Vector2i(18, 30)
	def.food = [Vector3i(74, 16, 3), Vector3i(74, 44, 3)]
	def.food_per_cell = 9
	def.stream_rects = [Rect2i(42, 3, 2, 54)]
	def.rock_circles = [Vector3i(30, 14, 3), Vector3i(58, 30, 3)]
	def.pebbles = 8
	def.workers = 80
	def.max_ants = 80
	def.goal_food = 150
	def.time_limit = 300
	def.par_time = 180
	def.par_cards = 15
	def.par_losses = 9
	def.cards = RuleLists.campaign_cards(
		[Cards.C_BARRIER, Cards.A_DIG, Cards.C_SCOUT, Cards.A_BRIDGE]
	)
	def.unlocks = [Cards.A_BRIDGE]
	def.solution = (
		RuleLists
		. program(
			W,
			"""
		sees_food not_carrying grab
		carrying at_nest drop
		carrying go_home lay_a
		barrier scout bridge
		smells_a follow_a
		wander
		"""
		)
	)
	def.other = (
		RuleLists
		. program(
			W,
			"""
		sees_food not_carrying grab
		carrying at_nest drop
		carrying go_home lay_a
		barrier bridge
		follow_a
		"""
		)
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
	def.max_ants = 72
	def.flood_period = 70
	def.flood_duration = 8
	def.goal_food = 200
	def.max_deaths = 3
	def.time_limit = 360
	def.par_time = 205
	def.par_cards = 14
	def.par_losses = 0
	def.cards = RuleLists.campaign_cards(
		[
			Cards.C_SMELLS_B,
			Cards.A_FOLLOW_B,
			Cards.M_LAY_B,
			Cards.C_FAR,
			Cards.C_STORM,
			Cards.C_SCOUT
		]
	)
	def.unlocks = [Cards.C_STORM, Cards.A_FOLLOW_C, Cards.M_LAY_C]
	def.solution = (
		RuleLists
		. program(
			W,
			"""
		storm go_home
		sees_food not_carrying grab
		carrying at_nest drop
		carrying go_home lay_a
		smells_a follow_a
		wander
		"""
		)
	)
	# Only the scouts look for food, the others wait at home, dry, until there is a road.
	def.other = (
		RuleLists
		. program(
			W,
			"""
		storm go_home
		sees_food not_carrying grab
		carrying at_nest drop
		carrying go_home lay_a
		smells_a follow_a
		scout wander
		"""
		)
	)
	return def


## Water around one pile, clay around the other, and only six rules for all of it.
static func island() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("island", 141)
	def.biome = "river"
	def.nest = Vector2i(14, 30)
	def.food = [Vector3i(56, 15, 3), Vector3i(80, 42, 3)]
	def.food_per_cell = 6
	def.stream_rects = [Rect2i(42, 3, 2, 24), Rect2i(68, 3, 2, 24), Rect2i(42, 25, 28, 2)]
	def.clay_rects = [Rect2i(60, 27, 5, 30), Rect2i(70, 26, 23, 3)]
	def.pebbles = 6
	def.workers = 80
	def.max_ants = 120
	def.brood_cost = 4
	def.goal_food = 200
	def.time_limit = 420
	def.par_time = 220
	def.par_cards = 15
	def.par_losses = 14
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
		RuleLists
		. program(
			W,
			"""
		sees_food not_carrying grab
		carrying at_nest drop
		carrying go_home lay_a
		barrier scout bridge
		barrier dig
		follow_a
		"""
		)
	)
	def.other = (
		RuleLists
		. program(
			W,
			"""
		sees_food not_carrying grab
		carrying at_nest drop
		carrying go_home lay_a
		barrier scout dig
		barrier bridge
		follow_a
		"""
		)
	)
	return def
