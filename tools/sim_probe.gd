extends SceneTree
## Headless tuning helper: plays every scenario with its starting board, with the plain
## forager that every player knows after chapter 2 (it should not be enough any more), with
## the reference solution, with the lean one and with the second idea, then times the ant loop
## with 2000 ants.
## Run: tools\sim_probe.cmd            (all scenarios and the bench)
##      tools\sim_probe.cmd storm      (one scenario, or several: storm,frost)
##      tools\sim_probe.cmd bench

const SEEDS: PackedInt32Array = [5, 9, 23]

var _defs: Array[ScenarioDef] = []
var _boards: Array[RuleSet] = []
var _names: PackedStringArray = PackedStringArray()
var _lines: PackedStringArray = PackedStringArray()


func _process(_delta: float) -> bool:
	var only: PackedStringArray = PackedStringArray()
	for raw: String in OS.get_cmdline_user_args():
		only = raw.split(",", false)
	for def: ScenarioDef in Scenarios.all():
		if only.is_empty() or only.has(def.id):
			_add(def, "start", def.starting_rules())
			var plain: RuleSet = def.starting_rules()
			var known: PackedInt32Array = RuleLists.forager(0, true)
			if def.uses_soldiers:
				known += RuleLists.guard()
			plain.apply_shared(_list_board(known), def.cards, RuleSet.CASTES)
			_add(def, "plain", plain)
			_add(def, "solved", def.solved_rules())
			if not def.lean.is_empty():
				_add(def, "lean", def.lean_rules())
			if not def.other.is_empty():
				_add(def, "other", def.other_rules())
	_lines.resize(_defs.size())
	# All threads but two: other programs want to run as well.
	var workers: int = maxi(OS.get_processor_count() - 8, 2)
	var group: int = WorkerThreadPool.add_group_task(_play, _defs.size(), workers)
	WorkerThreadPool.wait_for_group_task_completion(group)
	print("\n".join(_lines))
	if only.is_empty() or only.has("bench"):
		_bench()
	quit(0)
	return true


func _list_board(list: PackedInt32Array) -> RuleSet:
	var rules: RuleSet = RuleSet.new()
	rules.apply_list(list, false)
	return rules


func _add(def: ScenarioDef, label: String, rules: RuleSet) -> void:
	_defs.append(def)
	_boards.append(rules)
	_names.append(label)


func _play(index: int) -> void:
	var def: ScenarioDef = _defs[index]
	var line: String = "%-11s %-6s %2dc" % [def.id, _names[index], _boards[index].card_count()]
	for seed_value: int in SEEDS:
		var sim: ColonySim = ColonySim.new(def, _boards[index].copy(), seed_value)
		while sim.outcome == ColonySim.Outcome.RUNNING:
			sim.step()
		line += (
			" | %s %3ds st%3d dead%3d br%2d k%2d a%3d"
			% [
				"WON " if sim.outcome == ColonySim.Outcome.WON else "lost",
				int(sim.seconds()),
				sim.stock,
				sim.deaths,
				sim.bridged,
				sim.kills,
				sim.alive_count
			]
		)
	_lines[index] = line


func _bench() -> void:
	var def: ScenarioDef = Scenarios.sandbox()
	var built: int = Time.get_ticks_usec()
	WorldMap.build(def, SimRng.new(1))
	print("BENCH map build: %.1f ms" % (float(Time.get_ticks_usec() - built) / 1000.0))
	var sim: ColonySim = ColonySim.new(def, def.starting_rules())
	sim.spawn_per_tick = 50
	sim.queue_ants(RuleSet.WORKER, 1710)
	for warm: int in 1200:
		sim.step()
	var start: int = Time.get_ticks_usec()
	for measured: int in 600:
		sim.step()
	var usec: float = float(Time.get_ticks_usec() - start) / 600.0
	print(
		(
			"BENCH sim: ants=%d tick=%.3f ms (%.2f us per ant update), stock=%d"
			% [sim.alive_count, usec / 1000.0, usec / (float(sim.alive_count) / 4.0), sim.stock]
		)
	)
