extends GdUnitTestSuite
## HintLadder: following its last level solves every scenario, and it climbs step by step.


func _follow(ladder: HintLadder, rules: RuleSet) -> bool:
	if ladder.kind == HintLadder.Kind.MOVE_UP:
		return rules.swap_rules(ladder.caste, ladder.rule - 1, ladder.rule)
	return rules.place(ladder.caste, ladder.rule, ladder.slot, ladder.card)


func test_following_the_hints_solves_every_scenario() -> void:
	for def: ScenarioDef in Scenarios.all():
		var rules: RuleSet = def.starting_rules()
		var ladder: HintLadder = HintLadder.new(def)
		ladder.update(rules)
		var steps: int = 0
		while ladder.level != HintLadder.Level.NONE and steps < 40:
			assert_bool(_follow(ladder, rules)).is_true()
			ladder.update(rules)
			steps += 1
		assert_int(steps).is_between(1, 39)
		assert_bool(Array(rules.data) == Array(def.solved_rules().data)).is_true()


func test_help_climbs_from_words_to_the_card() -> void:
	var def: ScenarioDef = Scenarios.by_id("highway")
	var rules: RuleSet = def.starting_rules()
	var ladder: HintLadder = HintLadder.new(def)
	assert_bool(ladder.update(rules)).is_true()
	assert_int(ladder.level).is_equal(HintLadder.Level.NUDGE)
	assert_bool(ladder.update(rules)).is_false()
	assert_bool(ladder.ask()).is_true()
	assert_int(ladder.level).is_equal(HintLadder.Level.SLOT)
	assert_bool(ladder.advance(HintLadder.SECONDS_PER_LEVEL * 0.5)).is_false()
	assert_bool(ladder.advance(HintLadder.SECONDS_PER_LEVEL * 0.6)).is_true()
	assert_int(ladder.level).is_equal(HintLadder.Level.CARD)
	assert_int(ladder.card).is_equal(Cards.M_LAY_A)
	assert_bool(ladder.ask()).is_false()
	assert_bool(ladder.advance(999.0)).is_false()
	_follow(ladder, rules)
	assert_bool(ladder.update(rules)).is_true()
	assert_int(ladder.level).is_equal(HintLadder.Level.NONE)
	assert_bool(ladder.ask()).is_false()


## Everything is right and one rule more is on the board: without help for this the button went
## away just when nothing worked.
func test_a_rule_too_many_is_found_when_asked_or_lost() -> void:
	var def: ScenarioDef = Scenarios.by_id("order")
	var rules: RuleSet = def.solved_rules()
	var free: int = -1
	for row: int in RuleSet.MAX_RULES:
		if rules.rule_is_empty(RuleSet.WORKER, row):
			free = row
	assert_int(free).is_greater(0)
	rules.place(RuleSet.WORKER, free, RuleSet.SLOT_ACTION, Cards.A_GO_HOME)
	var ladder: HintLadder = HintLadder.new(def)
	assert_bool(ladder.update(rules)).is_true()
	assert_int(ladder.kind).is_equal(HintLadder.Kind.TAKE_AWAY)
	assert_int(ladder.rule).is_equal(free)
	assert_bool(ladder.quiet).is_true()
	assert_bool(ladder.advance(999.0)).is_false()
	assert_bool(ladder.ask()).is_true()
	assert_bool(ladder.quiet).is_false()
	assert_bool(ladder.ask()).is_false()
	rules.remove(RuleSet.WORKER, free, RuleSet.SLOT_ACTION)
	ladder.update(rules)
	assert_int(ladder.level).is_equal(HintLadder.Level.NONE)
	var other: HintLadder = HintLadder.new(def)
	rules.place(RuleSet.WORKER, free, RuleSet.SLOT_ACTION, Cards.A_GO_HOME)
	other.update(rules)
	assert_bool(other.count_loss()).is_true()
	assert_bool(other.quiet).is_false()


func test_a_loss_raises_the_help() -> void:
	var def: ScenarioDef = Scenarios.by_id("homeward")
	var ladder: HintLadder = HintLadder.new(def)
	ladder.update(def.starting_rules())
	assert_bool(ladder.count_loss()).is_true()
	assert_int(ladder.level).is_equal(HintLadder.Level.SLOT)
	assert_bool(ladder.count_loss()).is_false()


func test_an_empty_board_gets_help_only_when_asked() -> void:
	var def: ScenarioDef = Scenarios.by_id("storm")
	var ladder: HintLadder = HintLadder.new(def)
	ladder.update(def.starting_rules())
	assert_bool(ladder.quiet).is_true()
	assert_bool(ladder.advance(999.0)).is_false()
	assert_bool(ladder.count_loss()).is_false()
	assert_int(ladder.level).is_equal(HintLadder.Level.NUDGE)
	assert_bool(ladder.ask()).is_true()
	assert_bool(ladder.quiet).is_false()
	assert_int(ladder.level).is_equal(HintLadder.Level.NUDGE)
	assert_bool(ladder.ask()).is_true()
	assert_int(ladder.level).is_equal(HintLadder.Level.SLOT)


func test_first_scenario_shows_everything_at_once() -> void:
	var ladder: HintLadder = HintLadder.new(Scenarios.by_id("crumbs"))
	ladder.update(Scenarios.by_id("crumbs").starting_rules())
	assert_int(ladder.level).is_equal(HintLadder.Level.CARD)


func test_order_scenario_asks_to_move_a_rule() -> void:
	var def: ScenarioDef = Scenarios.by_id("order")
	var ladder: HintLadder = HintLadder.new(def)
	ladder.update(def.starting_rules())
	assert_int(ladder.kind).is_equal(HintLadder.Kind.MOVE_UP)


func test_sandbox_has_no_hints() -> void:
	var ladder: HintLadder = HintLadder.new(Scenarios.sandbox())
	assert_bool(ladder.update(RuleSet.new())).is_false()
	assert_int(ladder.level).is_equal(HintLadder.Level.NONE)
