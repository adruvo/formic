extends GdUnitTestSuite
## The balance check of BalanceTest for chapters 4 to 7.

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
			if not def.goal_hold:
				assert_float(solved.seconds()).is_less(float(def.time_limit))
	assert_int(wins).is_equal(SEEDS.size())
	# The solution is a fair par: on average it is inside one and a half par times.
	assert_float(total_seconds / float(maxi(wins, 1))).is_less(float(def.par_time) * 1.5)
	# The failure of the untouched board has a concrete explanation.
	var why: String = ColonyDiagnosis.of(played[0]).key
	assert_array(["DIAG_SLOW", "DIAG_CLOSE"]).not_contains([why])
	var cards: int = def.solved_rules().card_count()
	assert_int(ScenarioScore.stars(def, true, 9999.0, cards)).is_equal(2)


func test_haul() -> void:
	_check("haul")


func test_pits() -> void:
	_check("pits")


func test_leash() -> void:
	_check("leash")


func test_scouts() -> void:
	_check("scouts")


func test_clay() -> void:
	_check("clay")


func test_bridge() -> void:
	_check("bridge")


func test_storm() -> void:
	_check("storm")


func test_island() -> void:
	_check("island")


func test_frost() -> void:
	_check("frost")


func test_larder() -> void:
	_check("larder")


func test_rivals() -> void:
	_check("rivals")


func test_siege() -> void:
	_check("siege")


func test_nightfall() -> void:
	_check("nightfall")


func test_queen() -> void:
	_check("queen")
