extends GdUnitTestSuite
## Ants that stand still explain themselves: AntSenses sees what the loop sees, IdleReason names
## what is missing and the rule to change, IdleWatch decides when the player hears about it.

const W: int = RuleSet.WORKER
const S: int = RuleSet.SOLDIER


func _sim(id: String, workers: String, soldiers: String = "") -> ColonySim:
	var rules: RuleSet = RuleSet.new()
	rules.apply_list(RuleLists.program(W, workers) + RuleLists.program(S, soldiers), false)
	return ColonySim.new(Scenarios.by_id(id), rules, 4)


func _run(sim: ColonySim, ticks: int) -> void:
	for tick: int in ticks:
		sim.step()


func test_the_senses_agree_with_the_loop() -> void:
	# Every rule asks for one thing, so the rule an ant follows tells what it perceived.
	var programs: PackedStringArray = [
		"carrying go_home lay_a / sees_food grab / far go_home / smells_a follow_a / wander",
		"storm go_home / barrier wander / scout wander / at_nest wander / sees_food grab",
		"chance wander / hungry go_home / sees_enemy flee / stock_low wander / hurt go_home",
	]
	for id: String in ["storm", "haul", "bridge", "scouts"]:
		for program: String in programs:
			var sim: ColonySim = _sim(id, program)
			_run(sim, 1500)
			var looked: int = 0
			var agreed: int = 0
			for tick: int in 120:
				var phase: int = (sim.tick + 1) % ColonySim.PHASES
				var expected: Dictionary[int, int] = {}
				for index: int in range(phase, sim.count, ColonySim.PHASES):
					if sim.alive[index] != 0:
						expected[index] = _rule_for(sim.rules, AntSenses.facts(sim, index))
				sim.step()
				for index: int in expected:
					looked += 1
					agreed += int(expected[index] == sim.rule_of[index] or sim.alive[index] == 0)
			assert_int(looked).is_greater(100)
			# A trail may fade or the weather turn in the very tick between the two looks.
			assert_float(float(agreed) / float(looked)).is_greater(0.97)


func _rule_for(rules: RuleSet, facts: int) -> int:
	for rule: int in RuleSet.MAX_RULES:
		if not rules.rule_is_active(W, rule):
			continue
		var need: int = AntLoop.facts_of(rules.card_at(W, rule, 0), rules.card_at(W, rule, 1))
		if need & facts == need:
			return rule
	return ColonySim.NO_RULE


func test_ants_with_food_and_no_way_home_ask_for_a_rule() -> void:
	var sim: ColonySim = _sim(
		"homeward", "sees_food not_carrying grab / carrying at_nest drop / not_carrying wander"
	)
	_run(sim, 2400)
	var why: IdleReason = IdleReason.find(sim, 4)
	assert_object(why).is_not_null()
	assert_bool(why.carrying).is_true()
	assert_int(why.caste).is_equal(W)
	assert_int(why.count).is_greater(2)
	assert_array(Array(why.unmet)).contains_exactly([Cards.C_AT_NEST])
	assert_int(why.advice).is_equal(IdleReason.Advice.FILL)
	assert_int(why.rule).is_equal(3)
	assert_int(sim.rule_of[why.ant]).is_equal(ColonySim.NO_RULE)
	assert_bool(why.blocks(W, 1, Cards.C_AT_NEST, sim.rules)).is_true()
	assert_bool(why.blocks(W, 1, Cards.C_CARRYING, sim.rules)).is_false()
	assert_bool(why.blocks(S, 1, Cards.C_AT_NEST, sim.rules)).is_false()


func test_a_busy_colony_has_no_reason() -> void:
	var sim: ColonySim = _sim("homeward", "wander")
	_run(sim, 400)
	assert_object(IdleReason.find(sim)).is_null()


func test_an_empty_board_and_a_half_rule_are_named() -> void:
	var sim: ColonySim = _sim("beetles", "wander")
	_run(sim, 400)
	var why: IdleReason = IdleReason.find(sim)
	assert_int(why.caste).is_equal(S)
	assert_int(why.advice).is_equal(IdleReason.Advice.NO_RULES)
	sim.rules.place(S, 2, RuleSet.SLOT_CONDITION_A, Cards.C_SEES_ENEMY)
	why = IdleReason.find(sim)
	assert_int(why.advice).is_equal(IdleReason.Advice.FINISH)
	assert_int(why.rule).is_equal(2)


func test_a_full_board_names_the_rule_that_almost_fits() -> void:
	var sim: ColonySim = _sim(
		"pits",
		(
			"carrying at_nest drop / carrying go_home / sees_food not_carrying grab"
			+ " / sees_enemy flee / smells_a sees_food grab / smells_b follow_b"
		)
	)
	_run(sim, 400)
	var why: IdleReason = IdleReason.find(sim)
	assert_int(why.advice).is_equal(IdleReason.Advice.CHANGE)
	assert_bool(sim.rules.rule_is_active(W, why.rule)).is_true()
	# Rules for ants with food are not the ones to change for ants without.
	assert_int(why.rule).is_greater(1)


func test_the_same_reason_has_the_same_key() -> void:
	var sim: ColonySim = _sim("homeward", "sees_food grab")
	_run(sim, 200)
	var first: int = IdleReason.find(sim).key()
	_run(sim, 60)
	assert_int(IdleReason.find(sim).key()).is_equal(first)
	sim.rules.place(W, 1, RuleSet.SLOT_CONDITION_A, Cards.C_CARRYING)
	assert_int(IdleReason.find(sim).key()).is_not_equal(first)


func test_the_note_waits_and_stays_while_most_ants_stand() -> void:
	var sim: ColonySim = _sim("homeward", "sees_food grab")
	_run(sim, 200)
	var watch: IdleWatch = IdleWatch.new()
	watch.look(sim, 4, 0.5)
	assert_bool(watch.telling).is_false()
	for turn: int in 4:
		watch.look(sim, 4, 0.5)
	assert_bool(watch.telling).is_true()
	for turn: int in 40:
		watch.advance(0.5, true)
		watch.look(sim, 4, 0.5)
	assert_bool(watch.telling).is_true()
	# A new card closes the note until it is clear that it did not help.
	sim.rules.place(W, 1, RuleSet.SLOT_CONDITION_A, Cards.C_CARRYING)
	watch.look(sim, 4, 0.5)
	assert_bool(watch.telling).is_false()
	watch.reset()
	assert_object(watch.reason).is_null()


func test_a_small_group_is_told_once() -> void:
	var sim: ColonySim = _sim("scouts", "scout wander / not_carrying at_nest wander")
	_run(sim, 1500)
	var watch: IdleWatch = IdleWatch.new()
	var why: IdleReason = IdleReason.find(sim)
	if why == null or float(why.count) >= float(sim.alive_count) * IdleWatch.MOST:
		# Too many or too few: thin the group out by hand.
		for index: int in sim.count:
			sim.rule_of[index] = ColonySim.NO_RULE if index % 5 == 1 else 0
	for turn: int in 5:
		watch.look(sim, 6, 0.5)
	assert_bool(watch.telling).is_true()
	watch.advance(IdleWatch.READING + 1.0, false)
	assert_bool(watch.telling).is_true()
	watch.advance(IdleWatch.READING + 1.0, true)
	assert_bool(watch.telling).is_false()
	for turn: int in 5:
		watch.look(sim, 6, 0.5)
	assert_bool(watch.telling).is_false()
	assert_object(watch.reason).is_not_null()


func test_the_note_measures_itself_and_stays_on_the_map() -> void:
	var note: IdleNote = auto_free(IdleNote.new())
	add_child(note)
	var sim: ColonySim = _sim("homeward", "sees_food not_carrying grab / carrying at_nest drop")
	_run(sim, 300)
	note.tell(IdleReason.find(sim, 4))
	assert_bool(note.is_open()).is_true()
	var room: Vector2 = Vector2(1200.0, 760.0)
	for at: Vector2 in [Vector2(5.0, 5.0), Vector2(1195.0, 400.0), Vector2(600.0, 755.0)]:
		note.place(at, 20.0, room, 1.0)
		assert_bool(note.visible).is_true()
		assert_bool(Rect2(Vector2.ZERO, room).encloses(Rect2(note.position, note.size))).is_true()
	note.tell(null)
	note.place(Vector2(5.0, 5.0), 20.0, room, 1.0)
	assert_bool(note.visible).is_false()


func test_waiting_while_food_comes_in_may_be_the_plan() -> void:
	var def: ScenarioDef = Scenarios.by_id("scouts")
	var sim: ColonySim = ColonySim.new(def, def.solved_rules(), 5)
	var watch: IdleWatch = IdleWatch.new()
	var meant: bool = false
	var before: bool = false
	for look: int in 120:
		for tick: int in 24:
			sim.step()
		watch.look(sim, RuleSet.MAX_RULES, 0.4)
		if watch.reason != null:
			before = before or (watch.reason.meant and sim.delivered == 0)
			meant = meant or watch.reason.meant
			assert_bool(watch.reason.meant and watch.stuck).is_false()
	assert_bool(before).is_false()
	assert_bool(meant).is_true()
