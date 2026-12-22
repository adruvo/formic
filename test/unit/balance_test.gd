extends GdUnitTestSuite
## Headless balance check: a bot plays every scenario on fixed seeds, once with the board
## the player starts with (must lose: the puzzle needs the player) and once with the
## reference solution (must win, inside sane time bounds, and earn the card star).

const SEEDS: PackedInt32Array = [5, 9, 23]


func _check(id: String) -> void:
	var def: ScenarioDef = Scenarios.by_id(id)
	var wins: int = 0
	var total_seconds: float = 0.0
	var boards: Array[RuleSet] = [def.starting_rules(), def.solved_rules()]
	var played: Array[ColonySim] = ColonyBatch.play(def, boards, SEEDS).sims
	for index: int in SEEDS.size():
		assert_int(played[index].outcome).is_equal(ColonySim.Outcome.LOST)
		var solved: ColonySim = played[SEEDS.size() + index]
		if solved.outcome == ColonySim.Outcome.WON:
			wins += 1
			total_seconds += solved.seconds()
			assert_float(solved.seconds()).is_greater(10.0)
			assert_float(solved.seconds()).is_less(float(def.time_limit))
	assert_int(wins).is_equal(SEEDS.size())
	# The solution is a fair par: on average it is inside one and a half par times.
	assert_float(total_seconds / float(maxi(wins, 1))).is_less(float(def.par_time) * 1.5)
	# The failure of the untouched board has a concrete explanation.
	var why: String = ColonyDiagnosis.of(played[0]).key
	assert_array(["DIAG_SLOW", "DIAG_CLOSE"]).not_contains([why])
	var cards: int = def.solved_rules().card_count()
	assert_int(ScenarioScore.stars(def, true, 9999.0, cards)).is_equal(2)


## The result screen tells a player with all stars that fewer cards are enough. It is true.
func test_lean_boards_win_with_fewer_cards() -> void:
	var seen: int = 0
	for def: ScenarioDef in Scenarios.all():
		if def.lean.is_empty():
			continue
		seen += 1
		var saved: int = def.solved_rules().card_count() - def.lean_rules().card_count()
		assert_int(saved).override_failure_message(def.id).is_greater(0)
		for sim: ColonySim in ColonyBatch.play(def, [def.lean_rules()], SEEDS).sims:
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


func test_scratch() -> void:
	_check("scratch")


func test_breadcrumbs() -> void:
	_check("breadcrumbs")


func test_gate() -> void:
	_check("gate")


func test_spider() -> void:
	_check("spider")


func test_every_scenario_is_checked() -> void:
	var source: String = ""
	for file: String in ["balance_test", "balance_late_test"]:
		source += FileAccess.get_file_as_string("res://test/unit/%s.gd" % file)
	for id: String in Scenarios.ids():
		assert_str(source).contains('_check("%s")' % id)


func test_first_scenario_is_won_inside_two_minutes() -> void:
	var def: ScenarioDef = Scenarios.by_id("crumbs")
	for sim: ColonySim in ColonyBatch.play(def, [def.solved_rules()], SEEDS).sims:
		assert_float(sim.seconds()).is_less(90.0)
