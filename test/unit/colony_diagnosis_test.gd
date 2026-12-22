extends GdUnitTestSuite
## ColonyDiagnosis: a lost run is explained by what really went wrong in it.

const W: int = RuleSet.WORKER
const S: int = RuleSet.SOLDIER


func _open_def() -> ScenarioDef:
	var def: ScenarioDef = ScenarioDef.new()
	def.id = "test"
	def.nest = Vector2i(20, 30)
	def.food = [Vector3i(30, 30, 2)]
	def.workers = 12
	def.max_ants = 12
	def.goal_food = 60
	def.time_limit = 60
	return def


func _why(def: ScenarioDef, list: PackedInt32Array) -> ColonyDiagnosis:
	var rules: RuleSet = RuleSet.new()
	rules.apply_list(list, false)
	var sim: ColonySim = ColonySim.new(def, rules, 5)
	while sim.outcome == ColonySim.Outcome.RUNNING:
		sim.step()
	assert_int(sim.outcome).is_equal(ColonySim.Outcome.LOST)
	return ColonyDiagnosis.of(sim)


func _key(list: PackedInt32Array) -> String:
	var def: ScenarioDef = _open_def()
	def.cards = [Cards.A_GO_HOME]
	return _why(def, list).key


func _wander(rule: int) -> PackedInt32Array:
	return RuleLists.rule(W, rule, Cards.NONE, Cards.NONE, Cards.A_WANDER)


func test_food_chain_names_the_missing_link() -> void:
	assert_str(_key([])).is_equal("DIAG_NO_RULES")
	assert_str(_key(_wander(0))).is_equal("DIAG_NO_GRAB")
	assert_str(_key(RuleLists.grab(0) + RuleLists.drop(1))).is_equal("DIAG_IDLE")
	assert_str(_key(RuleLists.grab(0) + _wander(1))).is_equal("DIAG_NO_DROP")
	assert_str(_key(RuleLists.grab(0) + RuleLists.drop(1) + _wander(2))).is_equal("DIAG_NO_HOME")
	var early: PackedInt32Array = RuleLists.rule(W, 1, Cards.C_CARRYING, Cards.NONE, Cards.A_DROP)
	assert_str(_key(RuleLists.grab(0) + early + _wander(2))).is_equal("DIAG_DROPPED_EARLY")


func test_a_rule_without_condition_hides_the_ones_below() -> void:
	var why: ColonyDiagnosis = _why(
		_open_def(), RuleLists.grab(0) + _wander(1) + RuleLists.homeward(3)
	)
	assert_str(why.key).is_equal("DIAG_HIDDEN_RULE")
	assert_dict(why.values).is_equal({"rule": 2, "below": 4})


func test_trails_must_be_laid_and_followed() -> void:
	var def: ScenarioDef = _open_def()
	def.goal_food = 5000
	var base: PackedInt32Array = RuleLists.grab(0) + RuleLists.drop(1)
	var follow: PackedInt32Array = RuleLists.rule(
		W, 3, Cards.C_SMELLS_A, Cards.NONE, Cards.A_FOLLOW_A
	)
	var home: PackedInt32Array = RuleLists.rule(W, 2, Cards.C_CARRYING, Cards.NONE, Cards.A_GO_HOME)
	var why: ColonyDiagnosis = _why(def, base + RuleLists.homeward(2) + _wander(4))
	assert_str(why.key).is_equal("DIAG_TRAIL_UNUSED")
	assert_dict(why.values).is_equal({"trail": "A"})
	assert_str(_why(def, base + home + follow + _wander(4)).key).is_equal("DIAG_TRAIL_MISSING")
	def.cards = [Cards.M_LAY_A]
	assert_str(_why(def, base + home + _wander(4)).key).is_equal("DIAG_NO_TRAIL")
	assert_str(_why(def, RuleLists.forager(0, true)).key).is_equal("DIAG_SLOW")


func test_deaths_are_explained_by_their_cause() -> void:
	var expected: Dictionary[String, String] = {
		"storm": "DIAG_DROWNED",
		"haul": "DIAG_STARVED",
		"alarm": "DIAG_BITTEN",
		"beetles": "DIAG_",
	}
	for id: String in expected:
		var def: ScenarioDef = Scenarios.by_id(id)
		var why: ColonyDiagnosis = _why(def, RuleLists.forager(0, true))
		assert_str(why.key).starts_with(expected[id])
	var beetles: ScenarioDef = Scenarios.by_id("beetles")
	var blind: ColonyDiagnosis = _why(beetles, RuleLists.forager(0, true))
	# The advice never names a card that is not on the shelf.
	assert_bool(beetles.cards.has(Cards.A_FLEE)).is_false()
	assert_str(blind.key).is_equal("DIAG_NO_ATTACK")
	var leash: ScenarioDef = Scenarios.by_id("leash")
	assert_bool(leash.cards.has(Cards.A_FLEE)).is_false()
	assert_str(_why(leash, RuleLists.forager(0, true)).key).is_equal("DIAG_BITTEN_AWAY")
	var lame: ScenarioDef = _open_def()
	lame.uses_soldiers = true
	lame.soldiers = 6
	lame.goal_food = 0
	lame.goal_kills = 1
	lame.enemies = [Vector4i(0, EnemySwarm.BEETLE, 60, 30)]
	assert_str(_why(lame, _wander(0)).key).is_not_equal("DIAG_SLOW")
	lame.workers = 0
	assert_str(_why(lame, _wander(0)).key).is_equal("DIAG_NO_ATTACK")


func test_toadstools_and_strange_trails_are_named() -> void:
	var poisoned: ScenarioDef = _open_def()
	poisoned.food = []
	poisoned.poison = [Vector3i(30, 30, 2)]
	var bad: ColonyDiagnosis = _why(poisoned, RuleLists.forager(0, true))
	assert_str(bad.key).is_equal("DIAG_SPOILED")
	assert_int(bad.values.get("count", 0)).is_greater(0)
	var led_astray: ScenarioDef = _open_def()
	led_astray.goal_food = 5000
	led_astray.scents = [Vector4i(40, 50, 8, 0)]
	var list: PackedInt32Array = RuleLists.program(
		W,
		(
			"sees_food not_carrying grab\ncarrying at_nest drop\ncarrying go_home\n"
			+ "smells_a follow_a\nwander"
		)
	)
	assert_str(_why(led_astray, list).key).is_equal("DIAG_WRONG_TRAIL")


func test_every_explanation_is_translated_with_its_placeholders() -> void:
	var source: String = FileAccess.get_file_as_string("res://src/sim/colony_diagnosis.gd")
	var pattern: RegEx = RegEx.create_from_string('"(DIAG_[A-Z_]+)"')
	var seen: int = 0
	for found: RegExMatch in pattern.search_all(source):
		seen += 1
		for locale: String in ["en", "sk"]:
			var translation: Translation = TranslationServer.get_translation_object(locale)
			assert_str(String(translation.get_message(found.get_string(1)))).is_not_empty()
	assert_int(seen).is_greater(20)
