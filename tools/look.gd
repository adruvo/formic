extends "res://tools/playtest.gd"
## Pictures of fixed moments for judging the look, and an uncapped performance bench. The
## colony is stepped to a tick instead of waiting for it, so two versions of the game can be
## compared at the same moment.
##
## --look=all      every moment, saved to out/look/<width>x<height>/
## --look=motion   short frame sequences, for judging movement
## --look=bench    frame times of the sandbox with 2000 ants, vsync off, mean and p95
## --look=<name>   only the moments whose name starts with that
##
## Run: tools\look.cmd [WxH] [name]

## Look at the first living rival, wherever it is.
const FOE: Vector2 = Vector2(-1.0, -1.0)
const BENCH_ANTS: int = 2000
const BENCH_SECONDS: float = 8.0


func _ready() -> void:
	var window: Vector2i = get_window().size
	_out_dir = "res://out/look/%dx%d" % [window.x, window.y]
	_fresh_profile("en")
	await _wait(2.0)
	match argument:
		"bench":
			await _bench()
		"motion":
			await _motion()
		_:
			await _moments()
	SceneRouter.quit_game()


func _wants(label: String) -> bool:
	return argument == "all" or label.begins_with(argument)


func _moments() -> void:
	if _wants("menu"):
		await _wait(6.0)
		await _picture("menu")
	if _wants("board"):
		await _open("crumbs", false, 0)
		await _picture("board_first")
		await _open("beetles", false, 200)
		await _picture("board_full")
	await _scene("trail", "scent", 5400)
	await _scene("twoifs", "twoifs", 3600)
	await _scene("beetle", "beetles", 1500)
	await _scene("beetle_near", "beetles", 1500, FOE, 3.2)
	await _scene("alarm", "alarm", 2700)
	await _scene("raider_near", "alarm", 3000, Vector2(48.0, 30.0), 3.6)
	await _scene("storm", "storm", 3900)
	await _scene("dusk", "scratch", 3000)
	await _scene("gate_near", "gate", 4300, FOE, 2.6)
	await _scene("spider_near", "spider", 2400, FOE, 2.6)
	await _scene("pits", "pits", 3000)
	await _scene("clay", "clay", 3600)
	await _scene("bridge", "bridge", 6000)
	await _scene("frost", "frost", 3420)
	await _scene("rivals", "rivals", 3600)
	await _scene("queen", "queen", 9000)
	if _wants("sandbox"):
		await _crowd()
		await _picture("sandbox_far")
		_world().camera.look_at(Vector2(48.0, 30.0), 2.0)
		await _wait(0.8)
		await _picture("sandbox_mid")
		_world().camera.look_at(Vector2(44.0, 28.0), 4.2)
		await _wait(0.8)
		await _picture("sandbox_near")
	if _wants("result"):
		await _open("crumbs", true, 0)
		await _finish_run()
		await _wait(2.2)
		await _picture("result_win")
		await _open("highway", false, 0)
		await _finish_run()
		await _wait(1.2)
		await _picture("result_loss")
	if _wants("map"):
		for id: String in Scenarios.ids().slice(0, 9):
			ColonyProgress.record_win(Save.data, id, 2, 12, 100)
		get_tree().paused = false
		SceneRouter.go_to_scenarios()
		await _wait(2.4)
		await _picture("map")
		for page: int in [0, 2, 4, 6, 7]:
			get_tree().current_scene.call("show_page", page)
			await _wait(0.8)
			await _picture("map_page%d" % (page + 1))
		get_tree().current_scene.call("open_hatchery")
		await _wait(0.8)
		await _picture("map_hatchery")
	if _wants("settings"):
		get_tree().paused = false
		SceneRouter.go_to_menu()
		await _wait(2.0)
		get_tree().current_scene.call("_on_settings")
		await _wait(0.8)
		await _picture("settings")
	if _wants("credits"):
		get_tree().paused = false
		SceneRouter.go_to_menu()
		await _wait(2.0)
		get_tree().current_scene.call("_on_credits")
		await _wait(6.0)
		await _picture("credits")
	if _wants("ending"):
		get_tree().paused = false
		SceneRouter.go_to_ending()
		await _wait(14.0)
		await _picture("ending")
	if _wants("held"):
		await _open("pits", true, 900)
		var board: RulesPanel = get_tree().current_scene.call("panel")
		board.tray_tile(Cards.A_GRAB).activated.emit(board.tray_tile(Cards.A_GRAB))
		_world().selected = 5
		await _wait(0.6)
		await _picture("held")
	if _wants("empty"):
		await _open("storm", false, 0)
		await _picture("empty")
	if _wants("slovak"):
		Settings.set_language("sk")
		await _open("storm", true, 900)
		await _picture("slovak")
		Settings.set_language("en")


func _scene(
	label: String, id: String, ticks: int, at: Vector2 = Vector2.ZERO, zoom: float = 0.0
) -> void:
	if not _wants(label):
		return
	await _open(id, true, ticks)
	if zoom > 0.0:
		if at == FOE:
			at = _foe()
		_world().camera.look_at(at, zoom)
		await _wait(0.9)
	await _picture(label)


## Where the first living rival is now.
func _foe() -> Vector2:
	var sim: ColonySim = get_tree().current_scene.get("sim")
	for index: int in sim.enemies.count:
		if sim.enemies.alive[index] == 1:
			return Vector2(sim.enemies.x[index], sim.enemies.y[index])
	return Vector2(48.0, 30.0)


## Opens a scenario and steps the colony to a tick at once.
func _open(id: String, solved: bool, ticks: int) -> void:
	get_tree().paused = false
	var def: ScenarioDef = Scenarios.by_id(id)
	if def == null:
		_fail("no scenario %s" % id)
		return
	var board: RuleSet = def.solved_rules() if solved else def.starting_rules()
	ColonyProgress.save_rules(Save.data, id, board)
	GameSession.select(id)
	SceneRouter.go_to_game()
	await _wait(1.4)
	_expect_scene("Game")
	_step(ticks)
	await _wait(1.0)


func _step(ticks: int) -> void:
	var game: Node = get_tree().current_scene
	var runner: SimRunner = game.get("_runner")
	runner.finish()
	var sim: ColonySim = game.get("sim")
	for step: int in ticks:
		if sim.outcome != ColonySim.Outcome.RUNNING:
			return
		sim.step()
	sim.take_events()
	_world().write_ants()


func _finish_run() -> void:
	_step(100000)
	await _until_result(5.0)


func _world() -> WorldView:
	return get_tree().current_scene.call("world")


func _crowd() -> void:
	await _open(Scenarios.SANDBOX_ID, true, 0)
	var sim: ColonySim = get_tree().current_scene.get("sim")
	sim.spawn_per_tick = 20
	sim.queue_ants(RuleSet.WORKER, BENCH_ANTS - sim.colony_size())
	_step(4800)
	await _wait(1.0)


func _motion() -> void:
	await _open("beetles", true, 1150)
	_world().camera.look_at(_foe(), 4.2)
	await _wait(0.9)
	await _frames("fight", 8, 0.05)
	await _open("scent", true, 5400)
	_world().camera.look_at(Vector2(76.0, 44.0), 4.2)
	await _wait(0.9)
	await _frames("walk", 8, 0.05)


func _frames(label: String, count: int, gap: float) -> void:
	for index: int in count:
		await _picture("%s_%d" % [label, index])
		await _wait(gap)


func _picture(label: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [_out_dir, label]))


func _bench() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await _crowd()
	await _measure("far 1x")
	_world().camera.look_at(Vector2(48.0, 30.0), 3.0)
	await _measure("near 1x")
	_world().camera.reset()
	var settings: Node = Settings
	if settings.has_method("set_simple_effects"):
		settings.call("set_simple_effects", true)
		await _measure("far 1x simple effects")
		settings.call("set_simple_effects", false)
	await _key(KEY_E)
	await _measure("far 4x")


func _measure(label: String) -> void:
	await _wait(1.5)
	var times: PackedFloat32Array = PackedFloat32Array()
	var started: int = Time.get_ticks_usec()
	var last: int = started
	while last - started < int(BENCH_SECONDS * 1000000.0):
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		times.append(float(now - last) / 1000.0)
		last = now
	var total: float = 0.0
	for value: float in times:
		total += value
	times.sort()
	var sim: ColonySim = get_tree().current_scene.get("sim")
	print(
		(
			"BENCH %s: ants=%d mean %.2f ms, p50 %.2f, p95 %.2f, p99 %.2f, worst %.2f"
			% [
				label,
				sim.alive_count,
				total / float(times.size()),
				_part(times, 0.5),
				_part(times, 0.95),
				_part(times, 0.99),
				times[times.size() - 1]
			]
		)
	)


func _part(sorted: PackedFloat32Array, share: float) -> float:
	return sorted[mini(int(float(sorted.size()) * share), sorted.size() - 1)]
