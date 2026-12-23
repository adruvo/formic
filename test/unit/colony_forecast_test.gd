extends GdUnitTestSuite
## A program that works, but not well enough: the pace is carried on to the end of the time, and
## the player hears it as numbers and a rule, once.

const W: int = RuleSet.WORKER
const LOOK: float = 0.4
const LOOK_TICKS: int = 48
const GRAB_DROP: String = "sees_food not_carrying grab / carrying at_nest drop / "


func _sim(id: String, workers: String) -> ColonySim:
	var rules: RuleSet = RuleSet.new()
	rules.apply_list(RuleLists.program(W, workers), false)
	return ColonySim.new(Scenarios.by_id(id), rules, 4)


## Everything that is told until the run is over, in order.
func _hear_all(sim: ColonySim) -> Array[RuleTrouble]:
	var heard: Array[RuleTrouble] = []
	var watch: TroubleWatch = TroubleWatch.new()
	var before: bool = false
	while sim.outcome == ColonySim.Outcome.RUNNING:
		sim.step()
		if sim.tick % LOOK_TICKS != 0:
			continue
		watch.look(sim, LOOK)
		watch.advance(LOOK, true)
		if watch.telling and not before:
			heard.append(watch.trouble)
		before = watch.telling
	return heard


func test_a_colony_without_a_trail_hears_that_it_is_too_slow() -> void:
	var sim: ColonySim = _sim("highway", GRAB_DROP + "carrying go_home / wander")
	var heard: Array[RuleTrouble] = _hear_all(sim)
	assert_int(sim.outcome).is_equal(ColonySim.Outcome.LOST)
	assert_int(heard.size()).is_equal(1)
	assert_int(heard[0].kind).is_equal(RuleTrouble.Kind.LATE)
	assert_bool(heard[0].slow).is_true()
	assert_int(heard[0].goal).is_equal(sim.def.goal_food)
	# The number is a forecast, and not a bad one.
	assert_int(heard[0].count).is_between(sim.stock - 15, sim.stock + 15)
	# Most ants are looking for food. That is a fact, no advice.
	assert_int(heard[0].action).is_equal(Cards.A_WANDER)
	assert_bool(heard[0].members.is_empty()).is_false()


func test_a_rule_that_never_gets_its_turn_is_named() -> void:
	var sim: ColonySim = _sim("highway", GRAB_DROP + "wander / carrying go_home lay_a")
	var forecast: ColonyForecast = ColonyForecast.new()
	assert_object(RuleTrouble.behind(sim, forecast)).is_null()
	forecast.tight = true
	var trouble: RuleTrouble = RuleTrouble.behind(sim, forecast)
	assert_int(trouble.kind).is_equal(RuleTrouble.Kind.HIDDEN)
	assert_int(trouble.rule).is_equal(2)
	assert_int(trouble.below).is_equal(3)


func test_an_empty_larder_is_told_where_it_has_to_last() -> void:
	var def: ScenarioDef = Scenarios.by_id("larder")
	var sim: ColonySim = ColonySim.new(def, def.solved_rules(), 4)
	var forecast: ColonyForecast = ColonyForecast.new()
	for tick: int in ColonyForecast.EMPTY_TICKS + LOOK_TICKS:
		sim.step()
		sim.stock = 0
		if tick % LOOK_TICKS == 0:
			forecast.look(sim)
	assert_int(forecast.misses).is_equal(ColonyForecast.Goal.LARDER)
	assert_int(RuleTrouble.behind(sim, forecast).kind).is_equal(RuleTrouble.Kind.LARDER)


func test_nothing_is_said_early_and_a_new_rule_starts_anew() -> void:
	var sim: ColonySim = _sim("highway", GRAB_DROP + "carrying go_home / wander")
	var forecast: ColonyForecast = ColonyForecast.new()
	var limit: int = sim.def.time_limit * ColonySim.TICKS_PER_SECOND
	var first: int = -1
	for tick: int in limit - 1:
		sim.step()
		if sim.tick % LOOK_TICKS == 0:
			forecast.look(sim)
			if first < 0 and forecast.misses != ColonyForecast.Goal.NONE:
				first = sim.tick
	assert_int(first).is_greater_equal(int(float(limit) * ColonyForecast.FROM))
	assert_int(forecast.misses).is_equal(ColonyForecast.Goal.FOOD)
	sim.rules.place(W, 4, RuleSet.SLOT_ACTION, Cards.A_WANDER)
	forecast.look(sim)
	assert_int(forecast.misses).is_equal(ColonyForecast.Goal.NONE)
	forecast.reset()
	forecast.look(sim)
	assert_int(forecast.misses).is_equal(ColonyForecast.Goal.NONE)
