extends GdUnitTestSuite
## Players lay their cards while the colony already runs, not before it starts. A right idea must
## not depend on a perfect start, and a late one must not turn a plain program into a good one.

const SEEDS: int = 12
## Where the program of the first hour, laid late, still slips through now and then: at most so
## many of twelve. Everywhere else none.
const LATE_LUCK: Dictionary[String, int] = {"spider": 2}

var _sims: Array[ColonySim] = []
var _names: PackedStringArray = PackedStringArray()
## The boards that are laid while the colony already runs.
var _late: Array[RuleSet] = []
## Runs without hope are cut short. Not where every win counts: a right idea may start slowly.
var _cut_short: bool = false


## A player lays the cards while the colony already runs. The right idea must not depend on a
## perfect start: the known program and the second idea, laid some seconds late, win every time.
func test_the_right_idea_wins_after_a_late_start() -> void:
	for def: ScenarioDef in CrossPlay.later():
		_add_late(def, def.solved_rules(), "known program of " + def.id)
		if def.is_open_board():
			_add_late(def, def.other_rules(), "second idea of " + def.id)
	var wins: PackedInt32Array = _play_all_late()
	for index: int in wins.size():
		assert_int(wins[index]).override_failure_message(_names[index]).is_equal(SEEDS)
	_names.clear()


## Nor does a late start turn the program of the first hour into a good one.
func test_the_first_hour_program_never_wins_late_either() -> void:
	var first_hour: RuleSet = CrossPlay.first_hour()
	for def: ScenarioDef in CrossPlay.later():
		_add_late(def, CrossPlay.carried(def, first_hour), def.id)
	_cut_short = true
	var wins: PackedInt32Array = _play_all_late()
	for index: int in wins.size():
		var most: int = LATE_LUCK.get(_names[index], 0)
		assert_int(wins[index]).override_failure_message(_names[index]).is_less_equal(most)
	_names.clear()


func _add_late(def: ScenarioDef, rules: RuleSet, label: String) -> void:
	for seed_value: int in SEEDS:
		_sims.append(ColonySim.new(def, def.starting_rules(), seed_value))
	_late.append(CrossPlay.carried(def, rules))
	_names.append(label)


## Wins of every program that was added, out of SEEDS.
func _play_all_late() -> PackedInt32Array:
	var task: int = WorkerThreadPool.add_group_task(_play_late, _sims.size())
	WorkerThreadPool.wait_for_group_task_completion(task)
	var wins: PackedInt32Array = PackedInt32Array()
	wins.resize(_late.size())
	for index: int in _sims.size():
		@warning_ignore("integer_division")
		wins[index / SEEDS] += int(_sims[index].outcome == ColonySim.Outcome.WON)
	_sims.clear()
	_late.clear()
	_cut_short = false
	return wins


func _play_late(index: int) -> void:
	var sim: ColonySim = _sims[index]
	@warning_ignore("integer_division")
	var plan: RuleSet = _late[index / SEEDS]
	for step: int in 40 + (index % SEEDS) * 37 % 110:
		sim.step()
	sim.rules.clear_unlocked()
	sim.rules.apply_shared(plan, sim.def.cards, RuleSet.CASTES if sim.def.uses_soldiers else 1)
	while (
		sim.outcome == ColonySim.Outcome.RUNNING and not (_cut_short and CrossPlay.is_hopeless(sim))
	):
		sim.step()
