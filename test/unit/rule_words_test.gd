extends GdUnitTestSuite
## Programs written as words, the way the campaign files hold them.

const W: int = RuleSet.WORKER


func test_every_card_is_found_by_its_word() -> void:
	for card: int in Cards.KEYS:
		assert_int(Cards.by_key(Cards.KEYS[card])).is_equal(card)
	assert_int(Cards.by_key("no such card")).is_equal(Cards.NONE)


func test_a_program_in_words_is_the_same_as_the_built_one() -> void:
	var words: RuleSet = RuleSet.new()
	words.apply_list(
		RuleLists.program(
			W,
			(
				"sees_food not_carrying grab\ncarrying at_nest drop\ncarrying go_home lay_a\n"
				+ "smells_a follow_a\nwander"
			)
		),
		false
	)
	var built: RuleSet = RuleSet.new()
	built.apply_list(RuleLists.forager(0, true), false)
	assert_array(Array(words.data)).is_equal(Array(built.data))


func test_rules_move_down_and_cards_leave_a_tray() -> void:
	var list: PackedInt32Array = RuleLists.grab(0)
	var rules: RuleSet = RuleSet.new()
	rules.apply_list(RuleLists.below(2, list), false)
	assert_int(rules.card_at(W, 2, RuleSet.SLOT_ACTION)).is_equal(Cards.A_GRAB)
	assert_int(rules.card_at(W, 0, RuleSet.SLOT_ACTION)).is_equal(Cards.NONE)
	var tray: PackedInt32Array = PackedInt32Array([Cards.A_GRAB, Cards.A_DROP])
	assert_array(Array(RuleLists.without(tray, Cards.A_GRAB))).is_equal([Cards.A_DROP])


func test_the_dark_wood_has_its_own_file() -> void:
	var wood: Array[ScenarioDef] = [
		CampaignWood.beetles(), CampaignWood.alarm(), CampaignWood.gate(), CampaignWood.spider()
	]
	for def: ScenarioDef in wood:
		assert_bool(def.uses_soldiers).is_true()
		assert_int(Scenarios.by_id(def.id).chapter).is_equal(2)
