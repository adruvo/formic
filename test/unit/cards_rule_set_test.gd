extends GdUnitTestSuite
## Cards and RuleSet: the card catalogue and the board the player programs.

const W: int = RuleSet.WORKER
const S: int = RuleSet.SOLDIER


func test_card_ids_match_the_literals_of_the_sim_loop() -> void:
	# ColonySim's hot loop uses these numbers directly. Changing one breaks the rules.
	var conditions: PackedInt32Array = [
		Cards.C_CARRYING,
		Cards.C_NOT_CARRYING,
		Cards.C_SEES_FOOD,
		Cards.C_AT_NEST,
		Cards.C_SMELLS_A,
		Cards.C_SMELLS_B,
		Cards.C_SMELLS_C,
		Cards.C_SEES_ENEMY,
		Cards.C_HUNGRY,
		Cards.C_CHANCE,
		Cards.C_STOCK_LOW,
		Cards.C_STORM,
		Cards.C_FAR,
		Cards.C_SCOUT,
		Cards.C_HURT,
		Cards.C_BARRIER
	]
	for index: int in conditions.size():
		assert_int(conditions[index]).is_equal(index + 1)
	var actions: PackedInt32Array = [
		Cards.A_WANDER,
		Cards.A_GRAB,
		Cards.A_DROP,
		Cards.A_GO_HOME,
		Cards.A_FOLLOW_A,
		Cards.A_FOLLOW_B,
		Cards.A_FOLLOW_C,
		Cards.A_ATTACK,
		Cards.A_FLEE,
		Cards.A_DIG,
		Cards.A_BRIDGE
	]
	for index: int in actions.size():
		assert_int(actions[index]).is_equal(20 + index)
	assert_array([Cards.M_LAY_A, Cards.M_LAY_B, Cards.M_LAY_C]).is_equal([40, 41, 42])


func test_kinds_keys_and_channels() -> void:
	assert_int(Cards.all_ids().size()).is_equal(30)
	assert_bool(Cards.is_valid(Cards.NONE)).is_false()
	assert_bool(Cards.is_valid(999)).is_false()
	for card: int in Cards.all_ids():
		assert_bool(Cards.is_valid(card)).is_true()
		assert_str(Cards.name_key(card)).starts_with("CARD_")
		assert_str(Cards.tip_key(card)).ends_with("_TIP")
	assert_int(Cards.kind(Cards.C_HUNGRY)).is_equal(Cards.Kind.CONDITION)
	assert_int(Cards.kind(Cards.A_FLEE)).is_equal(Cards.Kind.ACTION)
	assert_int(Cards.kind(Cards.M_LAY_B)).is_equal(Cards.Kind.MARKER)
	assert_int(Cards.channel(Cards.C_SMELLS_B)).is_equal(1)
	assert_int(Cards.channel(Cards.A_FOLLOW_C)).is_equal(2)
	assert_int(Cards.channel(Cards.M_LAY_A)).is_equal(0)
	assert_int(Cards.channel(Cards.A_WANDER)).is_equal(-1)


func test_every_card_has_both_languages() -> void:
	for locale: String in ["en", "sk"]:
		var translation: Translation = TranslationServer.get_translation_object(locale)
		for card: int in Cards.all_ids():
			for key: String in [Cards.name_key(card), Cards.tip_key(card)]:
				assert_str(String(translation.get_message(key))).is_not_empty()


func test_place_checks_kind_range_and_lock() -> void:
	var rules: RuleSet = RuleSet.new()
	assert_bool(rules.place(W, 0, RuleSet.SLOT_ACTION, Cards.A_WANDER)).is_true()
	assert_int(rules.card_at(W, 0, RuleSet.SLOT_ACTION)).is_equal(Cards.A_WANDER)
	assert_bool(rules.place(W, 0, RuleSet.SLOT_ACTION, Cards.C_HUNGRY)).is_false()
	assert_bool(rules.place(W, 0, RuleSet.SLOT_MARKER, Cards.A_WANDER)).is_false()
	assert_bool(rules.place(W, 9, RuleSet.SLOT_ACTION, Cards.A_WANDER)).is_false()
	assert_bool(rules.place(5, 0, RuleSet.SLOT_ACTION, Cards.A_WANDER)).is_false()
	assert_bool(rules.place(W, 0, RuleSet.SLOT_ACTION, 999)).is_false()
	assert_int(rules.card_at(W, 99, 0)).is_equal(Cards.NONE)
	rules.preset(S, 1, RuleSet.SLOT_CONDITION_A, Cards.C_SEES_ENEMY, true)
	assert_bool(rules.is_locked(S, 1, RuleSet.SLOT_CONDITION_A)).is_true()
	assert_bool(rules.can_place(S, 1, RuleSet.SLOT_CONDITION_A, Cards.C_HUNGRY)).is_false()
	assert_int(rules.remove(S, 1, RuleSet.SLOT_CONDITION_A)).is_equal(Cards.NONE)
	assert_int(rules.remove(W, 0, RuleSet.SLOT_ACTION)).is_equal(Cards.A_WANDER)
	assert_int(rules.remove(W, 0, RuleSet.SLOT_ACTION)).is_equal(Cards.NONE)
	rules.preset(W, 0, RuleSet.SLOT_ACTION, Cards.C_HUNGRY, false)
	assert_int(rules.card_at(W, 0, RuleSet.SLOT_ACTION)).is_equal(Cards.NONE)


func test_version_grows_with_every_change() -> void:
	var rules: RuleSet = RuleSet.new()
	var before: int = rules.version
	rules.place(W, 0, RuleSet.SLOT_ACTION, Cards.A_WANDER)
	assert_int(rules.version).is_greater(before)


func test_swap_count_and_clear() -> void:
	var rules: RuleSet = RuleSet.new()
	rules.apply_list([W, 0, 2, Cards.A_GRAB, W, 0, 0, Cards.C_SEES_FOOD], true)
	rules.place(W, 1, RuleSet.SLOT_ACTION, Cards.A_WANDER)
	rules.place(W, 2, RuleSet.SLOT_ACTION, Cards.A_GO_HOME)
	rules.place(W, 2, RuleSet.SLOT_MARKER, Cards.M_LAY_A)
	assert_int(rules.card_count()).is_equal(5)
	assert_bool(rules.rule_has_lock(W, 0)).is_true()
	assert_bool(rules.swap_rules(W, 0, 1)).is_false()
	assert_bool(rules.swap_rules(W, 1, 1)).is_false()
	assert_bool(rules.swap_rules(W, 1, 7)).is_false()
	assert_bool(rules.swap_rules(W, 1, 2)).is_true()
	assert_int(rules.card_at(W, 1, RuleSet.SLOT_MARKER)).is_equal(Cards.M_LAY_A)
	assert_int(rules.card_at(W, 2, RuleSet.SLOT_ACTION)).is_equal(Cards.A_WANDER)
	assert_bool(rules.rule_is_active(W, 2)).is_true()
	assert_bool(rules.rule_is_active(W, 3)).is_false()
	assert_bool(rules.rule_is_empty(W, 3)).is_true()
	assert_bool(rules.rule_is_empty(W, 0)).is_false()
	rules.clear_unlocked()
	assert_int(rules.card_count()).is_equal(2)


func test_a_rule_without_an_action_is_not_active() -> void:
	var rules: RuleSet = RuleSet.new()
	rules.place(W, 0, RuleSet.SLOT_CONDITION_A, Cards.C_HUNGRY)
	assert_bool(rules.rule_is_active(W, 0)).is_false()


func test_copy_equals_and_save_round_trip() -> void:
	var rules: RuleSet = Scenarios.by_id("alarm").solved_rules()
	var twin: RuleSet = rules.copy()
	assert_bool(twin.equals(rules)).is_true()
	twin.clear_unlocked()
	assert_bool(twin.equals(rules)).is_false()
	var json: String = JSON.stringify(rules.to_array())
	var parsed: Array = JSON.parse_string(json)
	var loaded: RuleSet = Scenarios.by_id("alarm").starting_rules()
	loaded.load_array(parsed)
	assert_bool(loaded.equals(rules)).is_true()


func test_load_array_skips_garbage_and_locked_slots() -> void:
	var rules: RuleSet = RuleSet.new()
	rules.preset(W, 0, RuleSet.SLOT_ACTION, Cards.A_GRAB, true)
	var list: Array = []
	list.resize(RuleSet.SIZE + 5)
	list.fill(0)
	list[RuleSet.index_of(W, 0, RuleSet.SLOT_ACTION)] = Cards.A_FLEE
	list[RuleSet.index_of(W, 1, RuleSet.SLOT_ACTION)] = Cards.C_HUNGRY
	list[RuleSet.index_of(W, 2, RuleSet.SLOT_ACTION)] = "x"
	list[RuleSet.index_of(W, 3, RuleSet.SLOT_ACTION)] = 777
	list[RuleSet.index_of(S, 0, RuleSet.SLOT_ACTION)] = float(Cards.A_ATTACK)
	rules.load_array(list)
	assert_int(rules.card_at(W, 0, RuleSet.SLOT_ACTION)).is_equal(Cards.A_GRAB)
	assert_int(rules.card_at(W, 1, RuleSet.SLOT_ACTION)).is_equal(Cards.NONE)
	assert_int(rules.card_at(W, 3, RuleSet.SLOT_ACTION)).is_equal(Cards.NONE)
	assert_int(rules.card_at(S, 0, RuleSet.SLOT_ACTION)).is_equal(Cards.A_ATTACK)
	assert_int(rules.card_count()).is_equal(2)


func test_apply_shared_respects_locks_cards_and_castes() -> void:
	var board: RuleSet = RuleSet.new()
	board.preset(W, 0, RuleSet.SLOT_ACTION, Cards.A_GRAB, true)
	board.place(W, 5, RuleSet.SLOT_ACTION, Cards.A_WANDER)
	var other: RuleSet = RuleSet.new()
	other.place(W, 0, RuleSet.SLOT_ACTION, Cards.A_FLEE)
	other.place(W, 1, RuleSet.SLOT_ACTION, Cards.A_GO_HOME)
	other.place(W, 2, RuleSet.SLOT_ACTION, Cards.A_ATTACK)
	other.place(S, 0, RuleSet.SLOT_ACTION, Cards.A_GO_HOME)
	var allowed: PackedInt32Array = [Cards.A_GO_HOME, Cards.A_WANDER]
	assert_int(board.apply_shared(other, allowed, 1)).is_equal(3)
	assert_int(board.card_at(W, 0, RuleSet.SLOT_ACTION)).is_equal(Cards.A_GRAB)
	assert_int(board.card_at(W, 1, RuleSet.SLOT_ACTION)).is_equal(Cards.A_GO_HOME)
	assert_int(board.card_count()).is_equal(2)
	assert_int(board.apply_shared(board.copy(), allowed, 1)).is_equal(0)


func test_always_rules() -> void:
	var rules: RuleSet = RuleSet.new()
	assert_int(rules.first_always(W)).is_equal(-1)
	rules.place(W, 1, RuleSet.SLOT_ACTION, Cards.A_GO_HOME)
	rules.place(W, 1, RuleSet.SLOT_CONDITION_B, Cards.C_CARRYING)
	rules.place(W, 3, RuleSet.SLOT_ACTION, Cards.A_WANDER)
	assert_bool(rules.rule_is_always(W, 0)).is_false()
	assert_bool(rules.rule_is_always(W, 1)).is_false()
	assert_bool(rules.rule_is_always(W, 3)).is_true()
	assert_int(rules.first_always(W)).is_equal(3)
	rules.remove(W, 1, RuleSet.SLOT_CONDITION_B)
	assert_int(rules.first_always(W)).is_equal(1)
	assert_int(rules.first_always(S)).is_equal(-1)
