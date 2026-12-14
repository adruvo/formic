extends GdUnitTestSuite
## Headless balance check: a bot plays every scenario on fixed seeds, once with the board
## the player starts with (must lose: the puzzle needs the player) and once with the
## reference solution (must win, inside sane time bounds, and earn the card star).

const SEEDS: PackedInt32Array = [5, 9, 23]


func _play(def: ScenarioDef, rules: RuleSet, seed_value: int) -> ColonySim:
	var sim: ColonySim = ColonySim.new(def, rules, seed_value)
	while sim.outcome == ColonySim.Outcome.RUNNING:
		sim.step()
	return sim


func _check(id: String) -> void:
	var def: ScenarioDef = Scenarios.by_id(id)
	var wins: int = 0
	var total_seconds: float = 0.0
	for seed_value: int in SEEDS:
		var idle: ColonySim = _play(def, def.starting_rules(), seed_value)
		assert_int(idle.outcome).is_equal(ColonySim.Outcome.LOST)
		var solved: ColonySim = _play(def, def.solved_rules(), seed_value)
		if solved.outcome == ColonySim.Outcome.WON:
			wins += 1
			total_seconds += solved.seconds()
			assert_float(solved.seconds()).is_greater(10.0)
			assert_float(solved.seconds()).is_less(float(def.time_limit))
	assert_int(wins).is_equal(SEEDS.size())
	# The solution is a fair par: on average it is inside one and a half par times.
	assert_float(total_seconds / float(maxi(wins, 1))).is_less(float(def.par_time) * 1.5)
	# The failure of the untouched board has a concrete explanation.
	var lost: ColonySim = _play(def, def.starting_rules(), SEEDS[0])
	assert_array(["DIAG_SLOW", "DIAG_CLOSE"]).not_contains([ColonyDiagnosis.of(lost).key])
	var cards: int = def.solved_rules().card_count()
	assert_int(ScenarioScore.stars(def, true, 9999.0, cards)).is_equal(2)


## The result screen tells a player with all stars that fewer cards are enough. It is true.
func test_lean_boards_win_with_fewer_cards() -> void:
	var seen: int = 0
	for def: ScenarioDef in Scenarios.all():
		if def.spare.is_empty():
			continue
		seen += 1
		var saved: int = def.solved_rules().card_count() - def.lean_rules().card_count()
		assert_int(saved * 3).is_equal(def.spare.size())
		for seed_value: int in SEEDS:
			var sim: ColonySim = _play(def, def.lean_rules(), seed_value)
			assert_int(sim.outcome).override_failure_message(def.id).is_equal(ColonySim.Outcome.WON)
	assert_int(seen).is_greater(4)


func test_crumbs() -> void:
	_check("crumbs")


func test_homeward() -> void:
	_check("homeward")


func test_highway() -> void:
	_check("highway")


func test_scent() -> void:
	_check("scent")


func test_order() -> void:
	_check("order")


func test_twoifs() -> void:
	_check("twoifs")


func test_road() -> void:
	_check("road")


func test_beetles() -> void:
	_check("beetles")


func test_restless() -> void:
	_check("restless")


func test_alarm() -> void:
	_check("alarm")


func test_haul() -> void:
	_check("haul")


func test_storm() -> void:
	_check("storm")


func test_scratch() -> void:
	_check("scratch")


func test_every_scenario_is_checked_here() -> void:
	var source: String = FileAccess.get_file_as_string("res://test/unit/balance_test.gd")
	for id: String in Scenarios.ids():
		assert_str(source).contains('_check("%s")' % id)


func test_first_scenario_is_won_inside_two_minutes() -> void:
	var def: ScenarioDef = Scenarios.by_id("crumbs")
	for seed_value: int in SEEDS:
		assert_float(_play(def, def.solved_rules(), seed_value).seconds()).is_less(90.0)
