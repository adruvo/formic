extends GdUnitTestSuite
## Every scenario from the second chapter on needs its own idea. This plays the program of the
## first hour and the known solution of every earlier scenario on every later one, and fails
## when one of them is good enough there. One lucky run out of three is not good enough: a
## program has to win on two of the three seeds.
##
## The other half: the known program always wins, and every open board has a second winning
## program that is built differently.

const SEEDS: PackedInt32Array = [5, 9, 23]
const LATE_SEEDS: PackedInt32Array = [2, 7, 11, 31, 44]
## The seeds 0 to 11 for the one program everybody has.
const BET_SEEDS: int = 12
## The board of this scenario is what every player can build after the first chapter.
const FIRST_HOUR_ENDS: String = "order"

var _sims: Array[ColonySim] = []
var _names: PackedStringArray = PackedStringArray()


## The program every player already has wins nowhere, not on a single one of twelve seeds.
func test_the_first_hour_program_never_wins_later() -> void:
	var first_hour: RuleSet = _board(RuleLists.forager(0, true) + RuleLists.guard())
	for def: ScenarioDef in _later():
		for seed_value: int in BET_SEEDS:
			_sims.append(ColonySim.new(def, _carried(def, first_hour), seed_value))
		_names.append(def.id)
	var task: int = WorkerThreadPool.add_group_task(_play_out, _sims.size())
	WorkerThreadPool.wait_for_group_task_completion(task)
	for index: int in _names.size():
		var wins: int = 0
		for turn: int in BET_SEEDS:
			wins += int(_sims[index * BET_SEEDS + turn].outcome == ColonySim.Outcome.WON)
		assert_int(wins).override_failure_message(_names[index]).is_equal(0)
	_sims.clear()
	_names.clear()


func _play_out(index: int) -> void:
	var sim: ColonySim = _sims[index]
	while sim.outcome == ColonySim.Outcome.RUNNING and not _is_hopeless(sim):
		sim.step()


func test_no_earlier_solution_wins_a_later_scenario() -> void:
	for def: ScenarioDef in _later():
		var seen: Dictionary[PackedInt32Array, bool] = {}
		for earlier: ScenarioDef in Scenarios.all():
			if earlier.index >= def.index:
				break
			var carried: RuleSet = _carried(def, earlier.solved_rules())
			if not seen.has(carried.data):
				seen[carried.data] = true
				_add(def, carried, "the solution of " + earlier.id)
	_expect_no_winner()


## The right idea must not need luck. Where nothing can go wrong three seeds tell enough, where
## ants die twelve have to be won, every one of them.
func test_the_known_program_wins_every_time() -> void:
	for def: ScenarioDef in _later():
		_expect_all_won(def, def.solved_rules(), "known program of " + def.id)


func test_every_open_board_has_a_second_idea() -> void:
	for def: ScenarioDef in _later():
		if not def.is_open_board():
			continue
		assert_bool(def.other.is_empty()).override_failure_message(def.id).is_false()
		assert_bool(_is_different(def)).override_failure_message(def.id).is_true()
		_expect_all_won(def, def.other_rules(), "second idea of " + def.id)


func _expect_all_won(def: ScenarioDef, rules: RuleSet, label: String) -> void:
	var seeds: PackedInt32Array = SEEDS
	if ScenarioScore.offers_leaf(def):
		seeds = PackedInt32Array(range(BET_SEEDS))
	var wins: int = 0
	for sim: ColonySim in ColonyBatch.play(def, [rules], seeds).sims:
		wins += int(sim.outcome == ColonySim.Outcome.WON)
	assert_int(wins).override_failure_message(label).is_equal(seeds.size())


## Winter Larder gives the time, so its star asks for a fuller larder: the careful program does
## not get it, the brave one does.
func test_the_star_of_the_larder_needs_the_brave_program() -> void:
	var def: ScenarioDef = Scenarios.by_id("larder")
	var seeds: PackedInt32Array = PackedInt32Array(range(BET_SEEDS))
	for sim: ColonySim in ColonyBatch.play(def, [def.solved_rules()], seeds).sims:
		assert_bool(ScenarioScore.time_star(def, sim.seconds(), sim.stock)).is_false()
	for sim: ColonySim in ColonyBatch.play(def, [def.other_rules()], seeds).sims:
		assert_bool(ScenarioScore.time_star(def, sim.seconds(), sim.stock)).is_true()


## A player lays the cards while the colony already runs. The right idea must not depend on a
## perfect start: every known program, laid some time later, still wins four times out of five.
func test_the_right_idea_wins_after_a_late_start() -> void:
	for def: ScenarioDef in _later():
		for seed_value: int in LATE_SEEDS:
			_sims.append(ColonySim.new(def, def.starting_rules(), seed_value))
		_names.append(def.id)
	var task: int = WorkerThreadPool.add_group_task(_play_late, _sims.size())
	WorkerThreadPool.wait_for_group_task_completion(task)
	for index: int in _names.size():
		var wins: int = 0
		for turn: int in LATE_SEEDS.size():
			var sim: ColonySim = _sims[index * LATE_SEEDS.size() + turn]
			wins += int(sim.outcome == ColonySim.Outcome.WON)
		assert_int(wins).override_failure_message(_names[index]).is_greater_equal(4)
	_sims.clear()
	_names.clear()


func _play_late(index: int) -> void:
	var sim: ColonySim = _sims[index]
	for step: int in 40 + index * 37 % 110:
		sim.step()
	sim.rules.clear_unlocked()
	sim.rules.apply_shared(
		sim.def.solved_rules(), sim.def.cards, RuleSet.CASTES if sim.def.uses_soldiers else 1
	)
	while sim.outcome == ColonySim.Outcome.RUNNING:
		sim.step()


## Not the same rules in another order: at least one rule of the second program is in no place
## of the first one, or one caste does a different job.
func _is_different(def: ScenarioDef) -> bool:
	var first: Dictionary[String, bool] = _rules_of(def.solved_rules())
	var second: Dictionary[String, bool] = _rules_of(def.other_rules())
	return (
		first.keys().any(func(rule: String) -> bool: return not second.has(rule))
		or (second.keys().any(func(rule: String) -> bool: return not first.has(rule)))
	)


func _rules_of(rules: RuleSet) -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	for caste: int in RuleSet.CASTES:
		for rule: int in RuleSet.MAX_RULES:
			var cards: PackedInt32Array = PackedInt32Array([caste])
			for slot: int in RuleSet.STRIDE:
				cards.append(rules.card_at(caste, rule, slot))
			found[str(cards)] = true
	return found


func _later() -> Array[ScenarioDef]:
	var ends: int = Scenarios.by_id(FIRST_HOUR_ENDS).index
	return Scenarios.all().filter(func(def: ScenarioDef) -> bool: return def.index > ends)


func _board(list: PackedInt32Array) -> RuleSet:
	var rules: RuleSet = RuleSet.new()
	rules.apply_list(list, false)
	return rules


## The same program on another board: cards that are not in the shelf there drop out.
func _carried(def: ScenarioDef, rules: RuleSet) -> RuleSet:
	var board: RuleSet = def.starting_rules()
	board.clear_unlocked()
	board.apply_shared(rules, def.cards, RuleSet.CASTES if def.uses_soldiers else 1)
	return board


func _add(def: ScenarioDef, rules: RuleSet, label: String) -> void:
	var board: RuleSet = _carried(def, rules)
	for seed_value: int in SEEDS:
		_sims.append(ColonySim.new(def, board.copy(), seed_value))
	_names.append("%s wins %s" % [label, def.id])


func _expect_no_winner() -> void:
	var task: int = WorkerThreadPool.add_group_task(_play_one, _names.size())
	WorkerThreadPool.wait_for_group_task_completion(task)
	var winners: PackedStringArray = PackedStringArray()
	for index: int in _names.size():
		var wins: int = 0
		for turn: int in SEEDS.size():
			wins += int(_sims[index * SEEDS.size() + turn].outcome == ColonySim.Outcome.WON)
		if wins >= 2:
			winners.append(_names[index])
	assert_str("\n".join(winners)).is_empty()
	_sims.clear()
	_names.clear()


## Stops as soon as the answer is known: after two lost runs the third one changes nothing.
func _play_one(index: int) -> void:
	var lost: int = 0
	for turn: int in SEEDS.size():
		var sim: ColonySim = _sims[index * SEEDS.size() + turn]
		if lost == 2:
			return
		while sim.outcome == ColonySim.Outcome.RUNNING and not _is_hopeless(sim):
			sim.step()
		lost += int(sim.outcome != ColonySim.Outcome.WON)


## Half of the time is over and not even a tenth of the food is there.
func _is_hopeless(sim: ColonySim) -> bool:
	var half: int = sim.def.time_limit * ColonySim.TICKS_PER_SECOND / 2
	return sim.tick > half and not sim.def.goal_hold and sim.stock * 10 < sim.def.goal_food
