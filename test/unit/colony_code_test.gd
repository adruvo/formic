extends GdUnitTestSuite
## ColonyCode: shared programs survive the trip, anything else is refused.

const W: int = RuleSet.WORKER


func _same(a: RuleSet, b: RuleSet) -> bool:
	return Array(a.data) == Array(b.data)


func test_every_solution_survives_the_round_trip() -> void:
	for def: ScenarioDef in Scenarios.all():
		var rules: RuleSet = def.solved_rules()
		var code: String = ColonyCode.encode(rules)
		assert_str(code).starts_with(ColonyCode.PREFIX + "-")
		assert_int(code.length()).is_less(60)
		var back: RuleSet = ColonyCode.decode(code)
		assert_object(back).is_not_null()
		assert_bool(_same(back, rules)).is_true()
		# Locks are a property of the scenario, never of the code.
		assert_bool(Array(back.locked).has(1)).is_false()


func test_random_boards_survive_the_round_trip() -> void:
	var rng: SimRng = SimRng.new(99)
	var ids: PackedInt32Array = Cards.all_ids()
	for round_index: int in 200:
		var rules: RuleSet = RuleSet.new()
		for attempt: int in rng.range_int(0, 60):
			var card: int = ids[rng.range_int(0, ids.size() - 1)]
			rules.place(
				rng.range_int(0, 1),
				rng.range_int(0, RuleSet.MAX_RULES - 1),
				rng.range_int(0, RuleSet.STRIDE - 1),
				card
			)
		var back: RuleSet = ColonyCode.decode(ColonyCode.encode(rules))
		assert_bool(back != null and _same(back, rules)).is_true()


func test_people_may_retype_it_sloppily() -> void:
	var rules: RuleSet = Scenarios.by_id("storm").solved_rules()
	var code: String = ColonyCode.encode(rules)
	for text: String in [
		code.to_lower(),
		"  %s\n" % code,
		code.replace("-", " "),
		code.replace("-", ""),
		ColonyCode.PREFIX + code.substr(ColonyCode.PREFIX.length()).replace("0", "O")
	]:
		var back: RuleSet = ColonyCode.decode(text)
		assert_bool(back != null and _same(back, rules)).is_true()


func test_every_changed_letter_is_noticed() -> void:
	var code: String = ColonyCode.encode(Scenarios.by_id("storm").solved_rules())
	for index: int in range(ColonyCode.PREFIX.length() + 1, code.length()):
		if code[index] == "-":
			continue
		var place: int = ColonyCode.ALPHABET.find(code[index])
		var wrong: String = ColonyCode.ALPHABET[(place + 7) % 32]
		(
			assert_object(ColonyCode.decode(code.left(index) + wrong + code.substr(index + 1)))
			. is_null()
		)
		assert_object(ColonyCode.decode(code.left(index))).is_null()


func test_garbage_is_refused() -> void:
	var code: String = ColonyCode.encode(Scenarios.by_id("road").solved_rules())
	for text: String in [
		"",
		" ",
		"hello",
		"FORMIC",
		"FORMIC-",
		"FORMIC-0000",
		"FORMIC-ZZZZ-ZZZZ-ZZZZ",
		"FORMIC-!!!!-????",
		"FORMIC-\u0000\u0001 ",
		"FORMIC1-AAAA",
		"FORMIC-" + "Z".repeat(100000),
		code + "0",
		code + code,
		code.substr(1),
		String.chr(0x202e) + code,
		"FORMIC-한글",
		'{"a": 1}',
		"res://project.godot"
	]:
		assert_object(ColonyCode.decode(text)).is_null()


func test_random_texts_never_crash_and_never_break_the_rules() -> void:
	var rng: SimRng = SimRng.new(7)
	for round_index: int in 3000:
		var text: String = ColonyCode.PREFIX + "-"
		for letter: int in rng.range_int(0, 40):
			text += ColonyCode.ALPHABET[rng.range_int(0, 31)]
		var rules: RuleSet = ColonyCode.decode(text)
		if rules == null:
			continue
		for caste: int in RuleSet.CASTES:
			for rule: int in RuleSet.MAX_RULES:
				for slot: int in RuleSet.STRIDE:
					var card: int = rules.card_at(caste, rule, slot)
					assert_bool(card == Cards.NONE or Cards.is_valid(card)).is_true()


## Shared before digging and bridges came, with 13 bits for a rule.
func test_a_code_of_version_2_still_loads() -> void:
	var back: RuleSet = ColonyCode.decode("FORMIC-5HRE-0SR1-B846-AHW0-0J1G-AYR")
	assert_object(back).is_not_null()
	var worker: Array = [12, 0, 23, 0, 3, 2, 21, 0, 1, 4, 22, 0]
	worker.append_array([1, 0, 23, 40, 5, 0, 24, 0, 0, 0, 20])
	assert_array(Array(back.data).slice(0, worker.size())).is_equal(worker)
	assert_int(back.card_at(RuleSet.SOLDIER, 0, RuleSet.SLOT_ACTION)).is_equal(Cards.A_ATTACK)
	assert_str(ColonyCode.encode(back)).is_not_equal("FORMIC-5HRE-0SR1-B846-AHW0-0J1G-AYR")
