class_name CampaignLate
extends RefCounted
## Chapters 6 and 7: the first frost and the hollow with the red queen.

const W: int = RuleSet.WORKER
const S: int = RuleSet.SOLDIER


## The way home is too long for the warning. A warm compost heap that smells of C lies half
## way: whoever smells it goes there, the others go home.
static func frost() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("frost", 151)
	def.biome = "frost"
	def.nest = Vector2i(12, 30)
	def.food = [Vector3i(80, 18, 3), Vector3i(80, 42, 3)]
	def.food_per_cell = 12
	def.warm = [Vector3i(62, 30, 6)]
	def.scents = [Vector4i(62, 30, 25, 2)]
	def.frost_period = 45
	def.frost_duration = 9
	def.rock_circles = [Vector3i(40, 14, 3), Vector3i(40, 46, 3)]
	def.pebbles = 6
	def.workers = 60
	def.max_ants = 60
	def.goal_food = 100
	def.max_deaths = 10
	def.time_limit = 390
	def.par_time = 260
	def.par_cards = 15
	def.par_losses = 1
	def.cards = RuleLists.campaign_cards(
		[Cards.C_STORM, Cards.C_FAR, Cards.C_SCOUT, Cards.C_SMELLS_C, Cards.A_FOLLOW_C]
	)
	def.solution = (
		RuleLists
		. program(
			W,
			"""
		storm smells_c follow_c
		storm go_home
		sees_food not_carrying grab
		carrying at_nest drop
		carrying go_home lay_a
		follow_a
		"""
		)
	)
	# Distance instead of smell: whoever is far out goes to the heap.
	def.other = (
		RuleLists
		. program(
			W,
			"""
		storm far follow_c
		storm go_home
		sees_food not_carrying grab
		carrying at_nest drop
		carrying go_home lay_a
		follow_a
		"""
		)
	)
	return def


## Snow that never stops: every walk costs lives, and an empty larder costs all of them. The
## colony goes out only while the stock is low.
static func larder() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("larder", 161)
	def.biome = "frost"
	def.nest = Vector2i(40, 32)
	def.food = [Vector3i(60, 20, 3), Vector3i(22, 18, 3), Vector3i(58, 48, 3)]
	def.food_per_cell = 14
	def.chill = 0.0016
	def.hunger = true
	def.energy_seconds = 30
	def.start_stock = 15
	def.rock_circles = [Vector3i(54, 34, 3)]
	def.pebbles = 8
	def.workers = 60
	def.max_ants = 60
	def.goal_hold = true
	def.max_deaths = 17
	def.time_limit = 240
	def.par_time = 240
	def.par_stock = 100
	def.par_cards = 12
	def.par_losses = 4
	def.cards = RuleLists.campaign_cards(
		[Cards.C_FAR, Cards.C_SCOUT, Cards.C_HUNGRY, Cards.C_STOCK_LOW]
	)
	def.solution = (
		RuleLists
		. program(
			W,
			"""
		sees_food not_carrying grab
		carrying at_nest drop
		carrying go_home lay_a
		stock_low follow_a
		go_home
		"""
		)
	)
	# A third of the colony walks all winter. It costs more ants and fills the larder.
	def.other = (
		RuleLists
		. program(
			W,
			"""
		sees_food not_carrying grab
		carrying at_nest drop
		carrying go_home lay_a
		scout follow_a
		go_home
		"""
		)
	)
	return def


## The red nest is far and strong. Soldiers that crawl home hurt lay trail B on the way, and the
## fresh ones follow it back to the fight.
static func rivals() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("rivals", 171)
	def.biome = "frost"
	def.nest = Vector2i(14, 14)
	def.food = [Vector3i(40, 12, 3), Vector3i(16, 44, 3)]
	def.food_per_cell = 9
	def.rock_circles = [Vector3i(46, 32, 5), Vector3i(66, 18, 4)]
	def.pebbles = 8
	def.workers = 80
	def.soldiers = 48
	def.max_ants = 122
	def.brood_cost = 5
	def.start_stock = 20
	def.goal_food = 150
	def.goal_hill = true
	def.time_limit = 220
	def.max_deaths = 26
	def.par_time = 195
	def.par_cards = 20
	def.uses_soldiers = true
	def.enemies = [
		Vector4i(0, ScenarioDef.ENEMY_HILL, 80, 46),
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 70, 42),
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 76, 38),
	]
	def.hill_seconds = 12
	# Spiders that mend: a trickle of soldiers never gets through, a road back to the fight does.
	def.spiders_heal = 14
	def.par_losses = 11
	def.cards = RuleLists.war_cards([Cards.C_HURT, Cards.C_FAR, Cards.C_SCOUT])
	def.solution = (
		RuleLists.forager(0, true)
		+ RuleLists.program(
			S, "hurt go_home lay_b / sees_enemy attack / smells_b follow_b / wander"
		)
	)
	# Everybody who sees a foe calls for help: workers on the run, soldiers while they fight.
	def.other = (
		(
			RuleLists
			. program(
				W,
				"""
			sees_enemy flee lay_b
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
			hurt go_home lay_b
			sees_enemy attack lay_b
			follow_b
			"""
			)
		)
	)
	return def


## The rivals have walled themselves in with clay.
static func siege() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("siege", 181)
	def.biome = "hollow"
	def.nest = Vector2i(14, 30)
	def.food = [Vector3i(40, 12, 3), Vector3i(40, 48, 3)]
	def.food_per_cell = 8
	def.clay_rects = [Rect2i(66, 14, 4, 32), Rect2i(66, 14, 27, 4), Rect2i(66, 42, 27, 4)]
	def.rock_circles = [Vector3i(52, 30, 4)]
	def.pebbles = 8
	def.workers = 60
	def.soldiers = 30
	def.max_ants = 130
	def.brood_cost = 5
	def.goal_food = 340
	def.goal_hill = true
	def.time_limit = 390
	def.par_time = 180
	def.par_cards = 17
	def.uses_soldiers = true
	def.enemies = [
		Vector4i(0, ScenarioDef.ENEMY_HILL, 82, 30),
		Vector4i(0, ScenarioDef.ENEMY_BEETLE, 58, 14),
		Vector4i(0, ScenarioDef.ENEMY_BEETLE, 58, 46),
	]
	def.hill_seconds = 10
	def.par_losses = 9
	def.cards = RuleLists.war_cards(
		[Cards.C_HURT, Cards.C_FAR, Cards.C_SCOUT, Cards.C_BARRIER, Cards.A_DIG]
	)
	def.solution = (
		RuleLists.forager(0, true)
		+ RuleLists.program(S, "sees_enemy attack / barrier dig / wander")
	)
	def.other = (
		(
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


## The raiders come with the frost, when the workers have to be at home. Soldiers stand the
## cold for a while: the same sky sends one caste home and the other one out.
static func nightfall() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("nightfall", 191)
	def.biome = "hollow"
	def.nest = Vector2i(48, 30)
	def.food = [Vector3i(24, 14, 3), Vector3i(74, 46, 3), Vector3i(70, 14, 2), Vector3i(26, 46, 2)]
	def.food_per_cell = 14
	def.frost_period = 55
	def.frost_duration = 9
	def.rock_circles = [Vector3i(36, 24, 3), Vector3i(60, 36, 3)]
	def.pebbles = 8
	def.workers = 70
	def.soldiers = 24
	def.max_ants = 130
	def.brood_cost = 5
	def.start_stock = 20
	def.goal_food = 560
	def.max_deaths = 36
	def.time_limit = 330
	def.par_time = 170
	def.par_cards = 21
	def.uses_soldiers = true
	def.enemies = RuleLists.waves(ScenarioDef.ENEMY_RAIDER, 36, 55, 4, 6)
	def.enemies.append(Vector4i(0, ScenarioDef.ENEMY_SPIDER, 32, 12))
	def.goal_kills = 18
	def.par_losses = 6
	def.cards = RuleLists.war_cards([Cards.C_HURT, Cards.C_FAR, Cards.C_SCOUT, Cards.C_STORM])
	def.solution = (
		(
			RuleLists
			. program(
				W,
				"""
			storm go_home
			sees_enemy flee
			sees_food not_carrying grab
			carrying at_nest drop
			carrying go_home lay_a
			follow_a
			"""
			)
		)
		+ RuleLists.program(S, "sees_enemy attack / hurt go_home / storm go_home / wander")
	)
	def.lean = (
		(
			RuleLists
			. program(
				W,
				"""
			storm go_home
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
			go_home
			"""
			)
		)
	)
	def.other = (
		(
			RuleLists
			. program(
				W,
				"""
			storm go_home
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
			storm go_home
			follow_a
			"""
			)
		)
	)
	return def


## The last scenario: rival nests behind water and clay, spiders at the door.
static func queen() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("queen", 201)
	def.biome = "hollow"
	def.nest = Vector2i(12, 30)
	def.food = [Vector3i(28, 12, 3), Vector3i(28, 48, 3), Vector3i(76, 30, 3)]
	def.food_per_cell = 12
	def.stream_rects = [Rect2i(38, 3, 2, 54)]
	def.clay_rects = [Rect2i(64, 3, 3, 54)]
	def.pebbles = 6
	def.workers = 90
	def.soldiers = 60
	def.max_ants = 220
	def.brood_cost = 3
	def.goal_food = 260
	def.goal_hill = true
	def.time_limit = 540
	def.par_time = 360
	def.par_cards = 20
	def.par_losses = 55
	def.uses_soldiers = true
	def.enemies = [
		Vector4i(0, ScenarioDef.ENEMY_HILL, 80, 14),
		Vector4i(0, ScenarioDef.ENEMY_HILL, 80, 46),
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 56, 14),
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 56, 46),
	]
	def.hill_seconds = 12
	def.cards = Cards.all_ids()
	def.solution = (
		(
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
		+ RuleLists.program(S, "sees_enemy attack / barrier dig / follow_a")
	)
	def.other = (
		(
			RuleLists
			. program(
				W,
				"""
			sees_food not_carrying grab
			carrying at_nest drop
			carrying go_home lay_a
			barrier scout bridge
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
			barrier dig
			hurt go_home lay_b
			smells_b follow_b
			wander
			"""
			)
		)
	)
	return def
