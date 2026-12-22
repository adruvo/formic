class_name CampaignLate
extends RefCounted
## Chapters 6 and 7: the first frost and the hollow with the red queen.

const W: int = RuleSet.WORKER
const S: int = RuleSet.SOLDIER


static func frost() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("frost", 151)
	def.biome = "frost"
	def.nest = Vector2i(40, 30)
	def.food = [Vector3i(24, 20, 2), Vector3i(26, 44, 2), Vector3i(58, 40, 2), Vector3i(86, 12, 3)]
	def.food_per_cell = 12
	def.frost_period = 45
	def.frost_duration = 10
	def.rock_circles = [Vector3i(52, 20, 3), Vector3i(70, 32, 4)]
	def.pebbles = 8
	def.workers = 45
	def.max_ants = 45
	def.goal_food = 440
	def.max_deaths = 14
	def.time_limit = 300
	def.par_time = 165
	def.par_cards = 14
	def.par_losses = 0
	def.spare = [
		W,
		4,
		RuleSet.SLOT_CONDITION_A,
		W,
		1,
		RuleSet.SLOT_CONDITION_B,
	]
	def.cards = RuleLists.campaign_cards([Cards.C_STORM, Cards.C_FAR, Cards.C_SCOUT])
	def.solution = (
		RuleLists.rule(W, 0, Cards.C_STORM, Cards.NONE, Cards.A_GO_HOME)
		+ RuleLists.forager(1, true)
	)
	return def


## Frost outside, hunger inside. The stock must grow faster than the colony eats it.
static func larder() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("larder", 161)
	def.biome = "frost"
	def.nest = Vector2i(16, 44)
	def.food = [Vector3i(40, 40, 3), Vector3i(34, 18, 3), Vector3i(70, 30, 4)]
	def.food_per_cell = 12
	def.frost_period = 60
	def.frost_duration = 12
	def.hunger = true
	def.energy_seconds = 60
	def.start_stock = 40
	def.rock_circles = [Vector3i(54, 44, 4), Vector3i(52, 18, 3)]
	def.pebbles = 8
	def.workers = 60
	def.max_ants = 60
	def.goal_food = 480
	def.max_deaths = 12
	def.time_limit = 330
	def.par_time = 185
	def.par_cards = 14
	def.par_losses = 0
	def.spare = [W, 1, RuleSet.SLOT_ACTION]
	def.cards = RuleLists.campaign_cards(
		[Cards.C_STORM, Cards.C_FAR, Cards.C_SCOUT, Cards.C_HUNGRY, Cards.C_STOCK_LOW]
	)
	def.solution = (
		RuleLists.rule(W, 0, Cards.C_STORM, Cards.NONE, Cards.A_GO_HOME)
		+ RuleLists.rule(W, 1, Cards.C_HUNGRY, Cards.NONE, Cards.A_GO_HOME)
		+ RuleLists.grab(2)
		+ RuleLists.drop(3)
		+ RuleLists.homeward(4)
		+ RuleLists.rule(W, 5, Cards.NONE, Cards.NONE, Cards.A_FOLLOW_A)
	)
	return def


## The first rival nest. It sends raiders until it is torn down.
static func rivals() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("rivals", 171)
	def.biome = "frost"
	def.nest = Vector2i(14, 14)
	def.food = [Vector3i(44, 14, 3), Vector3i(20, 46, 3)]
	def.food_per_cell = 9
	def.rock_circles = [Vector3i(46, 32, 5), Vector3i(66, 18, 4)]
	def.pebbles = 8
	def.workers = 50
	def.soldiers = 26
	def.max_ants = 120
	def.brood_cost = 5
	def.start_stock = 20
	def.goal_food = 300
	def.goal_hill = true
	def.time_limit = 220
	def.par_time = 115
	def.par_cards = 20
	def.uses_soldiers = true
	def.enemies = [Vector4i(0, ScenarioDef.ENEMY_HILL, 80, 46)]
	def.hill_seconds = 14
	def.par_losses = 3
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
		W,
		0,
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
	def.cards = RuleLists.war_cards([Cards.C_HURT, Cards.C_FAR, Cards.C_SCOUT])
	def.solution = (
		RuleLists.rule(W, 0, Cards.C_SEES_ENEMY, Cards.NONE, Cards.A_FLEE, Cards.M_LAY_B)
		+ RuleLists.forager(1, true)
		+ RuleLists.rule(S, 0, Cards.C_SEES_ENEMY, Cards.NONE, Cards.A_ATTACK)
		+ RuleLists.rule(S, 1, Cards.C_SMELLS_B, Cards.NONE, Cards.A_FOLLOW_B)
		+ RuleLists.rule(S, 2, Cards.NONE, Cards.NONE, Cards.A_WANDER)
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
	def.time_limit = 330
	def.par_time = 180
	def.par_cards = 19
	def.uses_soldiers = true
	def.enemies = [
		Vector4i(0, ScenarioDef.ENEMY_HILL, 82, 30),
		Vector4i(0, ScenarioDef.ENEMY_BEETLE, 58, 14),
		Vector4i(0, ScenarioDef.ENEMY_BEETLE, 58, 46),
	]
	def.hill_seconds = 10
	def.par_losses = 7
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
		W,
		0,
		RuleSet.SLOT_ACTION,
		S,
		1,
		RuleSet.SLOT_CONDITION_A,
	]
	def.cards = RuleLists.war_cards(
		[Cards.C_HURT, Cards.C_FAR, Cards.C_SCOUT, Cards.C_BARRIER, Cards.A_DIG]
	)
	def.solution = (
		RuleLists.rule(W, 0, Cards.C_SEES_ENEMY, Cards.NONE, Cards.A_FLEE)
		+ RuleLists.forager(1, true)
		+ RuleLists.rule(S, 0, Cards.C_SEES_ENEMY, Cards.NONE, Cards.A_ATTACK)
		+ RuleLists.rule(S, 1, Cards.C_BARRIER, Cards.NONE, Cards.A_DIG)
		+ RuleLists.rule(S, 2, Cards.NONE, Cards.NONE, Cards.A_WANDER)
	)
	return def


## Frost, spiders and raiders in one long night.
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
	def.par_time = 140
	def.par_cards = 21
	def.uses_soldiers = true
	def.enemies = RuleLists.waves(ScenarioDef.ENEMY_RAIDER, 30, 40, 5, 4)
	def.enemies.append(Vector4i(0, ScenarioDef.ENEMY_SPIDER, 32, 12))
	def.enemies.append(Vector4i(0, ScenarioDef.ENEMY_SPIDER, 66, 48))
	def.par_losses = 7
	def.spare = [
		W,
		2,
		RuleSet.SLOT_CONDITION_B,
		S,
		3,
		RuleSet.SLOT_ACTION,
		S,
		2,
		RuleSet.SLOT_CONDITION_A,
		S,
		2,
		RuleSet.SLOT_ACTION,
		S,
		1,
		RuleSet.SLOT_CONDITION_A,
		S,
		0,
		RuleSet.SLOT_ACTION,
	]
	def.cards = RuleLists.war_cards([Cards.C_HURT, Cards.C_FAR, Cards.C_SCOUT, Cards.C_STORM])
	def.solution = (
		RuleLists.rule(W, 0, Cards.C_STORM, Cards.NONE, Cards.A_GO_HOME)
		+ RuleLists.rule(W, 1, Cards.C_SEES_ENEMY, Cards.NONE, Cards.A_FLEE)
		+ RuleLists.grab(2)
		+ RuleLists.drop(3)
		+ RuleLists.homeward(4)
		+ RuleLists.rule(W, 5, Cards.NONE, Cards.NONE, Cards.A_FOLLOW_A)
		+ RuleLists.rule(S, 0, Cards.C_STORM, Cards.NONE, Cards.A_GO_HOME)
		+ RuleLists.rule(S, 1, Cards.C_SEES_ENEMY, Cards.NONE, Cards.A_ATTACK)
		+ RuleLists.rule(S, 2, Cards.C_SMELLS_A, Cards.NONE, Cards.A_FOLLOW_A)
		+ RuleLists.rule(S, 3, Cards.NONE, Cards.NONE, Cards.A_WANDER)
	)
	return def


## The last scenario: three rival nests behind water and clay, spiders at the door.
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
	def.par_time = 315
	def.par_cards = 20
	def.par_losses = 42
	def.uses_soldiers = true
	def.enemies = [
		Vector4i(0, ScenarioDef.ENEMY_HILL, 80, 14),
		Vector4i(0, ScenarioDef.ENEMY_HILL, 80, 46),
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 56, 14),
		Vector4i(0, ScenarioDef.ENEMY_SPIDER, 56, 46),
	]
	def.hill_seconds = 12
	def.spare = [
		W,
		4,
		RuleSet.SLOT_CONDITION_A,
		W,
		4,
		RuleSet.SLOT_ACTION,
		W,
		3,
		RuleSet.SLOT_CONDITION_B,
		W,
		3,
		RuleSet.SLOT_CONDITION_A,
		W,
		2,
		RuleSet.SLOT_MARKER,
		W,
		0,
		RuleSet.SLOT_CONDITION_B,
		S,
		1,
		RuleSet.SLOT_CONDITION_A,
	]
	def.cards = Cards.all_ids()
	def.solution = (
		RuleLists.grab(0)
		+ RuleLists.drop(1)
		+ RuleLists.homeward(2)
		+ RuleLists.rule(W, 3, Cards.C_BARRIER, Cards.C_SCOUT, Cards.A_BRIDGE)
		+ RuleLists.rule(W, 4, Cards.C_BARRIER, Cards.NONE, Cards.A_DIG)
		+ RuleLists.rule(W, 5, Cards.NONE, Cards.NONE, Cards.A_FOLLOW_A)
		+ RuleLists.rule(S, 0, Cards.C_SEES_ENEMY, Cards.NONE, Cards.A_ATTACK)
		+ RuleLists.rule(S, 1, Cards.C_BARRIER, Cards.NONE, Cards.A_DIG)
		+ RuleLists.rule(S, 2, Cards.NONE, Cards.NONE, Cards.A_FOLLOW_A)
	)
	return def
