extends GdUnitTestSuite
## A rule that runs and gets nobody anywhere: RuleTrouble finds it, TroubleWatch decides when to
## say it. The other half matters as much: a program that works is never told off.

const W: int = RuleSet.WORKER
const S: int = RuleSet.SOLDIER
const LOOK: float = 0.4
const LOOK_TICKS: int = 48

var _sims: Array[ColonySim] = []
var _told: PackedStringArray = PackedStringArray()


func _sim(id: String, workers: String, soldiers: String = "") -> ColonySim:
	var rules: RuleSet = RuleSet.new()
	rules.apply_list(RuleLists.program(W, workers) + RuleLists.program(S, soldiers), false)
	return ColonySim.new(Scenarios.by_id(id), rules, 4)


## Runs until something is told, null when it never is.
func _hear(sim: ColonySim, seconds: int) -> RuleTrouble:
	var watch: TroubleWatch = TroubleWatch.new()
	for tick: int in seconds * ColonySim.TICKS_PER_SECOND:
		sim.step()
		if sim.tick % LOOK_TICKS == 0:
			watch.look(sim, LOOK)
			watch.advance(LOOK, true)
			if watch.telling:
				return watch.trouble
	return null


func test_going_home_inside_the_nest() -> void:
	var trouble: RuleTrouble = _hear(
		_sim("homeward", "sees_food not_carrying grab / carrying at_nest drop / go_home"), 40
	)
	assert_int(trouble.kind).is_equal(RuleTrouble.Kind.HOME)
	assert_int(trouble.rule).is_equal(2)
	assert_int(trouble.action).is_equal(Cards.A_GO_HOME)
	assert_int(trouble.count).is_greater(30)
	assert_bool(trouble.members.is_empty()).is_false()


func test_strolling_about_with_food() -> void:
	var trouble: RuleTrouble = _hear(
		_sim("crumbs", "sees_food not_carrying grab / carrying smells_b drop / wander"), 90
	)
	assert_int(trouble.kind).is_equal(RuleTrouble.Kind.STRAY)
	assert_int(trouble.rule).is_equal(2)
	assert_array(Array(trouble.truths)).is_equal([Cards.C_CARRYING])


func test_nothing_to_put_down() -> void:
	var trouble: RuleTrouble = _hear(_sim("crumbs", "drop / wander"), 40)
	assert_int(trouble.kind).is_equal(RuleTrouble.Kind.EMPTY)


func test_food_falls_down_where_it_was_found() -> void:
	var trouble: RuleTrouble = _hear(
		_sim("crumbs", "sees_food not_carrying grab / carrying drop / wander"), 90
	)
	assert_int(trouble.kind).is_equal(RuleTrouble.Kind.SPILL)
	assert_int(trouble.rule).is_equal(1)


func test_a_trail_that_nobody_lays() -> void:
	var sim: ColonySim = _sim("scratch", "carrying at_nest drop / carrying go_home / follow_a")
	var trouble: RuleTrouble = _hear(sim, 60)
	assert_int(trouble.kind).is_equal(RuleTrouble.Kind.NO_TRAIL)
	assert_str(trouble.trail()).is_equal("A")
	assert_bool(RuleTrouble.lays(sim.rules, 0)).is_false()


func test_a_trail_of_strangers() -> void:
	var trouble: RuleTrouble = _hear(
		_sim("road", "sees_food not_carrying grab / carrying at_nest drop / follow_a"), 60
	)
	assert_int(trouble.kind).is_equal(RuleTrouble.Kind.STRANGE)


func test_ants_that_die_under_one_rule() -> void:
	var trouble: RuleTrouble = _hear(
		_sim("pits", "sees_food not_carrying grab / carrying at_nest drop / wander"), 60
	)
	assert_int(trouble.kind).is_equal(RuleTrouble.Kind.DEADLY)
	assert_int(trouble.rule).is_equal(2)
	assert_int(trouble.count).is_greater_equal(4)


func test_the_dead_are_told_while_there_is_something_to_save() -> void:
	# Some seeds lose the ants in one go, others one by one.
	var list: String = "sees_food not_carrying grab / carrying at_nest drop / wander"
	for number: int in range(1, 9):
		var rules: RuleSet = RuleSet.new()
		rules.apply_list(RuleLists.program(W, list), false)
		var sim: ColonySim = ColonySim.new(Scenarios.by_id("pits"), rules, number)
		var trouble: RuleTrouble = _hear(sim, 60)
		assert_object(trouble).override_failure_message("silent on seed %d" % number).is_not_null()
		assert_int(sim.outcome).is_equal(ColonySim.Outcome.RUNNING)


func test_the_dead_are_counted_by_rule() -> void:
	var sim: ColonySim = _sim("pits", "wander")
	for tick: int in 2400:
		sim.step()
	var total: int = 0
	for number: int in sim.deaths_under:
		total += number
	assert_int(total).is_equal(sim.deaths)
	assert_int(sim.deaths_under[0]).is_greater(0)
	assert_object(RuleTrouble.deadly(sim, sim.deaths_under.duplicate(), 0)).is_null()


func test_a_new_board_gets_a_new_chance() -> void:
	var sim: ColonySim = _sim("homeward", "go_home")
	var watch: TroubleWatch = TroubleWatch.new()
	for tick: int in 40 * ColonySim.TICKS_PER_SECOND:
		sim.step()
		if sim.tick % LOOK_TICKS == 0:
			watch.look(sim, LOOK)
	assert_bool(watch.telling).is_true()
	# A stopped colony keeps the note as long as it takes to read it.
	watch.advance(TroubleWatch.READING * 2.0, false)
	assert_bool(watch.telling).is_true()
	sim.rules.place(W, 1, RuleSet.SLOT_ACTION, Cards.A_WANDER)
	watch.look(sim, LOOK)
	assert_bool(watch.telling).is_false()
	watch.reset()
	assert_object(watch.trouble).is_null()


## Every known program of every scenario, on two seeds: not one word.
func test_a_program_that_works_is_never_told_off() -> void:
	for def: ScenarioDef in Scenarios.all():
		if def.is_sandbox:
			continue
		var boards: Array[RuleSet] = [def.solved_rules()]
		if not def.lean.is_empty():
			boards.append(def.lean_rules())
		if not def.other.is_empty():
			boards.append(def.other_rules())
		for board: RuleSet in boards:
			for seed_value: int in [3, 8]:
				_sims.append(ColonySim.new(def, board.copy(), seed_value))
	_told.resize(_sims.size())
	var task: int = WorkerThreadPool.add_group_task(_play, _sims.size())
	WorkerThreadPool.wait_for_group_task_completion(task)
	assert_str("".join(_told)).is_empty()
	_sims.clear()


func _play(index: int) -> void:
	var sim: ColonySim = _sims[index]
	var watch: TroubleWatch = TroubleWatch.new()
	while sim.outcome == ColonySim.Outcome.RUNNING:
		sim.step()
		if sim.tick % LOOK_TICKS != 0:
			continue
		watch.look(sim, LOOK)
		watch.advance(LOOK, true)
		if watch.telling and _told[index].is_empty():
			_told[index] = "%s: %s\n" % [sim.def.id, RuleTrouble.Kind.find_key(watch.trouble.kind)]
