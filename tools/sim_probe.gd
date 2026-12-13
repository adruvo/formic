extends SceneTree
## Headless tuning helper: plays every scenario with its starting board and with the
## reference solution and prints the result, then times the ant loop with 2000 ants.
## Run: tools\sim_probe.cmd            (all scenarios and the bench)
##      tools\sim_probe.cmd storm      (one scenario)   tools\sim_probe.cmd bench


func _process(_delta: float) -> bool:
	var only: String = ""
	for raw: String in OS.get_cmdline_user_args():
		only = raw
	for def: ScenarioDef in Scenarios.all():
		if not only.is_empty() and not only.contains(def.id):
			continue
		for solved: bool in [false, true]:
			var rules: RuleSet = def.solved_rules() if solved else def.starting_rules()
			var line: String = "%-10s %-8s" % [def.id, "solved" if solved else "start"]
			for seed_value: int in [def.seed_value, 5, 9]:
				var sim: ColonySim = ColonySim.new(def, rules, seed_value)
				while sim.outcome == ColonySim.Outcome.RUNNING:
					sim.step()
				line += (
					" | %s t=%3d stock=%3d dead=%3d kills=%d ants=%3d"
					% [
						"WON " if sim.outcome == ColonySim.Outcome.WON else "LOST",
						int(sim.seconds()),
						sim.stock,
						sim.deaths,
						sim.kills,
						sim.alive_count
					]
				)
			print(line)
	if only.is_empty() or only == "bench":
		_bench()
	quit(0)
	return true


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
