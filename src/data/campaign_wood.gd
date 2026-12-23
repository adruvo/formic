class_name CampaignWood
extends RefCounted
## Chapter 3: the dark wood with its first enemies, where soldiers get rules of their own.

const W: int = RuleSet.WORKER
const S: int = RuleSet.SOLDIER


static func beetles() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("beetles", 55)
	def.biome = "dusk"
	def.nest = Vector2i(14, 30)
	def.food = [Vector3i(64, 30, 4)]
	def.food_per_cell = 6
	def.rock_rects = [Rect2i(34, 3, 6, 21), Rect2i(34, 37, 6, 20)]
	def.rock_circles = [Vector3i(56, 12, 4), Vector3i(56, 48, 4)]
	def.pebbles = 6
	def.workers = 130
	def.soldiers = 20
	def.max_ants = 170
	def.brood_cost = 5
	def.goal_food = 80
	def.goal_kills = 3
	def.max_deaths = 7
	def.time_limit = 420
	def.par_time = 215
	def.par_cards = 25
	def.uses_soldiers = true
	def.enemies = [
		Vector4i(0, ScenarioDef.ENEMY_BEETLE, 37, 28),
		Vector4i(0, ScenarioDef.ENEMY_BEETLE, 37, 33),
		Vector4i(0, ScenarioDef.ENEMY_BEETLE, 52, 30),
	]
	def.par_losses = 6
	def.cards = RuleLists.campaign_cards([Cards.C_SEES_ENEMY, Cards.A_ATTACK])
	def.unlocks = [Cards.C_SEES_ENEMY, Cards.A_ATTACK]
	def.solution = (
		(
			RuleLists
			. program(
				W,
				"""
			sees_food not_carrying grab
			carrying at_nest drop
			carrying go_home lay_a
			smells_a follow_a
			"""
			)
		)
		+ (
			RuleLists
			. program(
				S,
				"""
			sees_enemy attack
			sees_food not_carrying grab
			carrying at_nest drop
			carrying go_home lay_a
			smells_a follow_a
			wander
			"""
			)
		)
	)
	# The soldiers do everything and the workers stay at home. Slower.
	def.other = (
		RuleLists
		. program(
			S,
			"""
		sees_enemy attack
		sees_food not_carrying grab
		carrying at_nest drop
		carrying go_home lay_a
		smells_a follow_a
		wander
		"""
		)
	)
	def.lean = def.other
	return def


## Beetles turn up at both piles, far from the soldiers. An ant that smells the alarm passes it
## on, so the news runs home faster than the danger grows.
static func alarm() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("alarm", 66)
	def.biome = "dusk"
	def.nest = Vector2i(48, 30)
	def.food = [Vector3i(12, 12, 3), Vector3i(84, 48, 3)]
	def.food_per_cell = 12
	def.rock_circles = [Vector3i(30, 34, 4), Vector3i(66, 24, 4), Vector3i(48, 10, 3)]
	def.pebbles = 8
	def.workers = 60
	def.soldiers = 19
	def.max_ants = 120
	def.brood_cost = 5
	def.goal_food = 200
	def.goal_kills = 8
	def.max_deaths = 16
	def.time_limit = 240
	def.par_time = 140
	def.par_cards = 22
	def.uses_soldiers = true
	def.enemies = [
		Vector4i(20, ScenarioDef.ENEMY_BEETLE, 18, 18),
		Vector4i(20, ScenarioDef.ENEMY_BEETLE, 22, 14),
		Vector4i(55, ScenarioDef.ENEMY_BEETLE, 78, 42),
		Vector4i(55, ScenarioDef.ENEMY_BEETLE, 74, 46),
		Vector4i(90, ScenarioDef.ENEMY_BEETLE, 20, 20),
		Vector4i(90, ScenarioDef.ENEMY_BEETLE, 76, 40),
		Vector4i(120, ScenarioDef.ENEMY_BEETLE, 18, 16),
		Vector4i(120, ScenarioDef.ENEMY_BEETLE, 78, 44),
	]
	def.par_losses = 8
	def.cards = RuleLists.war_cards([])
	def.unlocks = [Cards.A_FLEE]
	def.solution = (
		(
			RuleLists
			. program(
				W,
				"""
			sees_enemy flee lay_b
			sees_food not_carrying grab
			carrying at_nest drop
			smells_b carrying go_home lay_b
			carrying go_home lay_a
			follow_a
			"""
			)
		)
		+ RuleLists.program(S, "sees_enemy attack / smells_b follow_b / go_home")
	)
	# Soldiers patrol the road instead of waiting for a call.
	def.other = (
		(
			RuleLists
			. program(
				W,
				"""
			sees_enemy flee
			sees_food not_carrying grab
			carrying at_nest drop
			carrying go_home lay_a
			follow_a
			"""
			)
		)
		+ (
			RuleLists
			. program(
				S,
				"""
			sees_enemy attack
			smells_a follow_a
			wander
			"""
			)
		)
	)
	return def


## Stag beetles in armor come to the nest one after another. Few soldiers, so they fight at the
## door, where the hurt ones heal, and what falls there feeds the colony.
static func gate() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("gate", 71)
	def.biome = "dusk"
	def.nest = Vector2i(48, 30)
	def.food = [Vector3i(26, 16, 2), Vector3i(70, 44, 2)]
	def.food_per_cell = 7
	def.prey = 40
	def.rock_circles = [Vector3i(36, 34, 3), Vector3i(60, 26, 3)]
	def.pebbles = 8
	def.workers = 50
	def.soldiers = 11
	def.max_ants = 62
	def.start_stock = 20
	def.goal_food = 300
	def.goal_kills = 5
	def.max_deaths = 3
	def.time_limit = 270
	def.par_time = 140
	def.par_cards = 17
	def.uses_soldiers = true
	def.enemies = [
		Vector4i(10, ScenarioDef.ENEMY_STAG, 88, 30),
		Vector4i(40, ScenarioDef.ENEMY_STAG, 48, 6),
		Vector4i(75, ScenarioDef.ENEMY_STAG, 6, 50),
		Vector4i(79, ScenarioDef.ENEMY_STAG, 6, 12),
		Vector4i(115, ScenarioDef.ENEMY_STAG, 88, 8),
	]
	def.par_losses = 2
	def.cards = RuleLists.war_cards([Cards.C_HURT])
	def.unlocks = [Cards.C_HURT]
	def.solution = (
		(
			RuleLists
			. program(
				W,
				"""
			sees_enemy flee
			sees_food not_carrying grab
			carrying at_nest drop
			carrying go_home lay_a
			follow_a
			"""
			)
		)
		+ RuleLists.program(S, "hurt go_home / sees_enemy attack / go_home")
	)
	# What falls at the door is enough food, so no trail is needed.
	def.other = (
		(
			RuleLists
			. program(
				W,
				"""
			sees_enemy flee
			carrying at_nest drop
			carrying go_home
			grab
			"""
			)
		)
		+ (
			RuleLists
			. program(
				S,
				"""
			hurt go_home
			sees_enemy attack
			go_home
			"""
			)
		)
	)
	return def


## One soldier alone is lost in the web. Low stock is a signal that everybody gets at the same
## moment: the soldiers wait at home until the larder is full and then leave together.
static func spider() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("spider", 106)
	def.biome = "dusk"
	def.nest = Vector2i(14, 30)
	def.food = [Vector3i(43, 30, 3), Vector3i(82, 14, 3), Vector3i(82, 46, 3)]
	def.food_per_cell = 6
	def.rock_rects = [Rect2i(48, 3, 4, 16), Rect2i(48, 26, 4, 9), Rect2i(48, 42, 4, 15)]
	def.pebbles = 7
	def.prey = 20
	def.workers = 70
	def.soldiers = 3
	def.max_ants = 132
	# Every third crumb raises a soldier. The stock is low until the last one has hatched.
	def.brood_soldiers = true
	def.brood_cost = 3
	def.stock_low_limit = 173
	def.spiders_heal = 3
	def.goal_food = 213
	def.card_limit = 20
	def.goal_kills = 2
	def.max_deaths = 21
	def.time_limit = 300
	def.par_time = 180
	def.par_cards = 20
	def.uses_soldiers = true
	def.enemies = [
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 52, 22),
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 52, 38),
	]
	def.par_losses = 14
	def.cards = RuleLists.war_cards([Cards.C_HURT, Cards.C_STOCK_LOW])
	def.unlocks = [Cards.C_STOCK_LOW]
	def.solution = (
		(
			RuleLists
			. program(
				W,
				"""
			sees_enemy flee
			sees_food not_carrying grab
			carrying at_nest drop
			carrying go_home lay_a
			follow_a
			"""
			)
		)
		+ RuleLists.program(S, "stock_low go_home / sees_enemy attack / wander")
	)
	def.other = (
		(
			RuleLists
			. program(
				W,
				"""
			sees_enemy flee
			sees_food not_carrying grab
			carrying at_nest drop
			carrying go_home lay_a
			follow_a
			"""
			)
		)
		+ (
			RuleLists
			. program(
				S,
				"""
			stock_low go_home
			sees_enemy attack lay_b
			smells_b follow_b
			wander
			"""
			)
		)
	)
	return def
