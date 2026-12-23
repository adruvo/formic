class_name CampaignEarly
extends RefCounted
## Chapters 1 and 2: the leaf litter, where every scenario teaches one card, and the moss
## meadow, where the board starts empty.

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
	def.lean = RuleLists.rule(W, 3, Cards.NONE, Cards.NONE, Cards.A_FOLLOW_A)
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
	def.lean = (
		RuleLists.homeward(2)
		+ RuleLists.rule(W, 3, Cards.NONE, Cards.NONE, Cards.A_FOLLOW_A)
		+ RuleLists.rule(W, 4, Cards.NONE, Cards.NONE, Cards.A_WANDER)
	)
	return def


## Toadstools stand on the way and look like food. Where it smells of C, an ant without a load
## has to keep to the road: only two conditions together say that.
static func two_ifs() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("twoifs", 51)
	def.biome = "moss"
	def.nest = Vector2i(48, 46)
	def.food = [Vector3i(16, 14, 3), Vector3i(48, 9, 3), Vector3i(80, 14, 3)]
	def.poison = [Vector3i(33, 29, 2), Vector3i(48, 27, 2), Vector3i(63, 29, 2)]
	def.scents = [Vector4i(33, 29, 7, 2), Vector4i(48, 27, 7, 2), Vector4i(63, 29, 7, 2)]
	def.food_per_cell = 9
	def.pebbles = 8
	def.workers = 50
	def.max_ants = 110
	def.brood_cost = 4
	def.goal_food = 120
	def.time_limit = 240
	def.par_time = 80
	def.par_cards = 15
	def.cards = RuleLists.campaign_cards([Cards.C_SMELLS_C])
	def.unlocks = [Cards.C_NOT_CARRYING, Cards.C_AT_NEST, Cards.C_SMELLS_C]
	def.preset_free = RuleLists.below(1, RuleLists.forager(0, true))
	def.solution = RuleLists.program(W, "smells_c not_carrying follow_a")
	def.lean = (
		RuleLists.program(W, "smells_c wander") + RuleLists.below(1, RuleLists.forager(0, true))
	)
	# Grab is the search as well, and the smell itself points to the road.
	def.other = (
		RuleLists
		. program(
			W,
			"""
		carrying at_nest drop
		carrying go_home lay_a
		smells_c follow_a
		grab
		"""
		)
	)
	return def


## An old trail A of strangers leads into nothing, and everybody who trusts it is lost there.
static func road() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.base("road", 33)
	def.biome = "moss"
	def.nest = Vector2i(48, 30)
	def.food = [Vector3i(12, 10, 3), Vector3i(84, 50, 3)]
	def.food_per_cell = 7
	def.scents = [Vector4i(48, 14, 12, 0), Vector4i(48, 46, 12, 0)]
	def.rock_rects = [Rect2i(26, 3, 3, 26), Rect2i(66, 31, 3, 26)]
	def.pebbles = 8
	def.workers = 40
	def.max_ants = 100
	def.brood_cost = 4
	def.goal_food = 100
	def.time_limit = 210
	def.par_time = 105
	def.par_cards = 12
	def.cards = RuleLists.campaign_cards([Cards.C_SMELLS_B, Cards.A_FOLLOW_B, Cards.M_LAY_B])
	def.unlocks = [Cards.C_SMELLS_B, Cards.A_FOLLOW_B, Cards.M_LAY_B]
	def.preset_locked = RuleLists.grab(0) + RuleLists.drop(1)
	def.solution = RuleLists.below(
		2, RuleLists.program(W, "carrying go_home lay_b / smells_b follow_b / wander")
	)
	# The false road as a wall: whoever smells it turns back home and starts again.
	def.other = RuleLists.below(
		2, RuleLists.program(W, "carrying go_home lay_b / smells_a go_home / follow_b")
	)
	return def


## The first empty board, and the card that every program ended with is missing.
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
	def.time_limit = 240
	def.par_time = 110
	def.par_cards = 10
	def.cards = RuleLists.without(RuleLists.campaign_cards([]), Cards.A_WANDER)
	def.unlocks = [Cards.C_SEES_FOOD, Cards.A_GRAB, Cards.A_DROP]
	def.solution = (
		RuleLists
		. program(
			W,
			"""
		sees_food not_carrying grab
		carrying at_nest drop
		carrying go_home lay_a
		follow_a
		"""
		)
	)
	# Ants without food that are told to grab go and look for some.
	def.other = (
		RuleLists
		. program(
			W,
			"""
		carrying at_nest drop
		carrying go_home lay_a
		sees_food grab
		smells_a follow_a
		grab
		"""
		)
	)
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
	def.par_time = 215
	def.par_cards = 8
	def.card_limit = 8
	def.cards = RuleLists.campaign_cards([])
	def.solution = (
		RuleLists
		. program(
			W,
			"""
		carrying at_nest drop
		carrying go_home
		sees_food grab
		wander
		"""
		)
	)
	def.lean = RuleLists.program(W, "carrying at_nest drop / carrying go_home / grab")
	# Grab is the search as well, so two cards do the work of three.
	def.other = def.lean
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
	def.par_time = 130
	def.par_cards = 10
	def.cards = RuleLists.without(
		RuleLists.campaign_cards([Cards.C_SMELLS_B, Cards.A_FOLLOW_B, Cards.M_LAY_B]),
		Cards.A_GO_HOME
	)
	def.solution = (
		RuleLists
		. program(
			W,
			"""
		sees_food not_carrying grab
		carrying at_nest drop
		carrying follow_b
		wander lay_b
		"""
		)
	)
	# The busiest form: a second trail that leads out to the food.
	def.other = (
		RuleLists
		. program(
			W,
			"""
		sees_food not_carrying grab
		carrying at_nest drop
		carrying follow_b lay_a
		follow_a lay_b
		"""
		)
	)
	return def

## The beetles sit right where the workers would look for food. Soldiers go first, carry the
## first crumbs home and so open a road, the workers wait until they smell it.
