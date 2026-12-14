extends SceneTree
## Headless fairness check of the scenarios: is the reference solution the only way, and
## does a trivial board win? Tries every single change of the starting board and of the
## solved board (place, remove, move up) on one seed, confirms the winners on two more.
## Run: tools\sim_probe.cmd search          (all scenarios, takes many minutes)
##      tools\sim_probe.cmd search:order    (one scenario)

const SEEDS: PackedInt32Array = [5, 9, 23]
const WORKERS: int = 4

var _def: ScenarioDef
var _boards: Array[RuleSet] = []
var _names: PackedStringArray = PackedStringArray()
var _times: PackedFloat32Array = PackedFloat32Array()


func _process(_delta: float) -> bool:
	var only: String = ""
	for raw: String in OS.get_cmdline_user_args():
		only = raw.trim_prefix("search").trim_prefix(":")
	for def: ScenarioDef in Scenarios.all():
		if only.is_empty() or only == def.id:
			_def = def
			_report("start ", def.starting_rules())
			_report("solved", def.solved_rules())
	quit(0)
	return true


func _report(label: String, from: RuleSet) -> void:
	_boards.clear()
	_names.clear()
	_collect(from)
	_times.resize(_boards.size())
	_times.fill(0.0)
	var group: int = WorkerThreadPool.add_group_task(_try, _boards.size(), WORKERS)
	WorkerThreadPool.wait_for_group_task_completion(group)
	var wins: int = 0
	var leaner: PackedStringArray = PackedStringArray()
	var faster: PackedStringArray = PackedStringArray()
	for index: int in _boards.size():
		if _times[index] <= 0.0:
			continue
		wins += 1
		var line: String = "%s %.0fs" % [_names[index], _times[index]]
		if _boards[index].card_count() < _def.par_cards:
			leaner.append(line)
		if _times[index] < float(_def.par_time):
			faster.append(line)
	print("%-9s %s boards=%3d win=%3d" % [_def.id, label, _boards.size(), wins])
	print("    under par cards: ", ", ".join(leaner.slice(0, 12)))
	print("    under par time:  ", ", ".join(faster.slice(0, 12)))


## Average time of a board that wins on every seed, 0 when it loses on one.
func _try(index: int) -> void:
	var total: float = 0.0
	for seed_value: int in SEEDS:
		var sim: ColonySim = ColonySim.new(_def, _boards[index].copy(), seed_value)
		while sim.outcome == ColonySim.Outcome.RUNNING:
			sim.step()
		if sim.outcome != ColonySim.Outcome.WON:
			return
		total += sim.seconds()
	_times[index] = total / float(SEEDS.size())


func _collect(from: RuleSet) -> void:
	_add(from, "as is")
	for caste: int in RuleSet.CASTES if _def.uses_soldiers else 1:
		for rule: int in RuleSet.MAX_RULES:
			for slot: int in RuleSet.STRIDE:
				var name: String = "%s%d.%d" % ["WS"[caste], rule + 1, slot]
				var less: RuleSet = from.copy()
				if less.remove(caste, rule, slot) != Cards.NONE:
					_add(less, name + " out")
				for card: int in _def.cards:
					var more: RuleSet = from.copy()
					if (
						card != from.card_at(caste, rule, slot)
						and more.place(caste, rule, slot, card)
					):
						if more.rule_is_active(caste, rule):
							_add(more, "%s %s" % [name, Cards.KEYS[card]])
			var moved: RuleSet = from.copy()
			if rule > 0 and moved.swap_rules(caste, rule, rule - 1):
				_add(moved, "%s%d up" % ["WS"[caste], rule + 1])


func _add(board: RuleSet, label: String) -> void:
	_boards.append(board)
	_names.append(label)
