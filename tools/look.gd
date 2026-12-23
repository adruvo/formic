extends "res://tools/playtest.gd"
## Pictures of fixed moments for judging the look, and an uncapped performance bench. The
## colony is stepped to a tick instead of waiting for it, so two versions of the game can be
## compared at the same moment.
##
## --look=all      every moment, saved to out/look/<width>x<height>/
## --look=motion   short frame sequences, for judging movement
## --look=moments  frame sequences of the big moments, from just before to just after
## --look=bench    frame times of the sandbox with 2000 ants, vsync off, mean and p95
## --look=bench_near     only zoomed in, twice
## --look=bench_simple   the same with simple effects
## --look=calm     how much of the picture changes its brightness at 4x and 16x, see _calm()
## --look=<name>   only the moments whose name starts with that
##
## Run: tools\look.cmd [WxH] [name]

## Look at the first living rival, wherever it is.
const FOE: Vector2 = Vector2(-1.0, -1.0)
const BENCH_ANTS: int = 2000
const BENCH_SECONDS: float = 8.0


func _ready() -> void:
	_exact_window()
	await _wait(0.3)
	var window: Vector2i = get_window().size
	_out_dir = out_root() + "/look/%dx%d" % [window.x, window.y]
	_fresh_profile("en")
	InputHints.set(&"pointing", true)
	await _wait(2.0)
	match argument:
		"bench":
			await _bench()
		"bench_near":
			await _bench_near()
		"bench_simple":
			await _bench_simple()
		"weak":
			await _weak()
		"calm":
			await _calm()
		"motion":
			await _motion()
		"moments":
			await _big_moments()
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
	if _wants("idle"):
		await _idle_ants()
	if _wants("wrong"):
		await _wrong_rules()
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
	await _scene("compost_near", "frost", 3420, Vector2(62.0, 30.0), 2.4)
	await _scene("larder", "larder", 3000)
	await _scene("toadstool_near", "twoifs", 3000, Vector2(48.0, 27.0), 3.0)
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
		for page: int in [0, 2, 4, 6]:
			get_tree().current_scene.call("show_page", page)
			await _wait(0.8)
			await _picture("map_page%d" % (page + 1))
		get_tree().current_scene.call("open_hatchery")
		await _wait(0.8)
		await _picture("map_hatchery")
		for id: String in Scenarios.ids():
			ColonyProgress.record_win(Save.data, id, 3, 12, 100)
		SceneRouter.go_to_scenarios()
		await _wait(3.4)
		await _picture("map_full")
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
	if _wants("story"):
		for id: String in ["crumbs", "road", "spider", "bridge"]:
			await _open(id, false, 0)
			await _picture("story_" + id)
	if _wants("chapter"):
		await _chapters()
	if _wants("ending"):
		await _ending()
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


## The queen after every chapter, while the chamber fills and when all is done.
func _chapters() -> void:
	for chapter: int in Scenarios.CHAPTERS:
		for def: ScenarioDef in Scenarios.of_chapter(chapter):
			ColonyProgress.record_win(Save.data, def.id, 2, 12, 100)
		ColonyProgress.set_told(Save.data, chapter)
		get_tree().paused = false
		SceneRouter.go_to_scenarios()
		await _wait(1.6)
		if chapter == 0:
			await _picture("chapter_filling")
		await _wait(4.5)
		await _picture("chapter_%d" % (chapter + 1))


func _ending() -> void:
	get_tree().paused = false
	SceneRouter.go_to_ending()
	await _wait(5.0)
	await _picture("ending_queen")
	await _key(KEY_SPACE)
	await _key(KEY_SPACE)
	await _wait(1.0)
	await _picture("ending_card")
	await _key(KEY_ENTER)
	await _wait(4.0)
	await _picture("ending_rule")
	await _wait(5.0)
	await _picture("ending")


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


## Ants that stand still because no rule fits them: a board with a gap, one that has soldiers
## without a single card, and one where standing still is the plan.
func _idle_ants() -> void:
	await _open("haul", true, 0)
	await _idle_board(
		"sees_food not_carrying grab / carrying at_nest drop / not_carrying wander", 3000
	)
	await _picture("idle_carrying")
	await _open("beetles", true, 0)
	await _idle_board("sees_food not_carrying grab")
	await _picture("idle_empty_board")
	# In small jumps: ants that die one by one must not look like a massacre.
	await _open("scouts", true, 0)
	for part: int in 10:
		_step(240)
		await _wait(0.6)
	await _picture("idle_on_purpose")


## Rules that run and get nobody anywhere.
func _wrong_rules() -> void:
	var carry: String = "sees_food not_carrying grab / carrying at_nest drop / "
	await _wrong_rule("wrong_home", "homeward", "go_home", 600)
	await _wrong_rule("wrong_deadly", "pits", carry + "wander", 780)
	await _wrong_rule("wrong_strangers", "road", carry + "carrying go_home / follow_a", 1200)
	await _slow_program()


## A program that works, only not well enough. Its pace is known after half of the time.
func _slow_program() -> void:
	await _open("highway", false, 0)
	var rules: RuleSet = get_tree().current_scene.get("rules")
	var program: String = "sees_food not_carrying grab / carrying at_nest drop / "
	rules.apply_list(
		RuleLists.program(RuleSet.WORKER, program + "carrying go_home / wander"), false
	)
	var board: RulesPanel = get_tree().current_scene.call("panel")
	board.refresh()
	for part: int in 32:
		_step(300)
		await _wait(0.45)
	await _picture("wrong_slow")


func _wrong_rule(label: String, id: String, program: String, ticks: int) -> void:
	await _open(id, false, 0)
	var game: Node = get_tree().current_scene
	var rules: RuleSet = game.get("rules")
	rules.apply_list(RuleLists.program(RuleSet.WORKER, program), false)
	if id == "homeward":
		rules.data = Scenarios.by_id(id).starting_rules().data
		rules.place(RuleSet.WORKER, 2, RuleSet.SLOT_ACTION, Cards.A_GO_HOME)
	var board: RulesPanel = game.call("panel")
	board.refresh()
	# The colony has to notice the new rules before the time jumps.
	await _wait(0.9)
	_step(ticks)
	await _wait(5.0)
	await _picture(label)


## Films the map in small pictures and prints how much its brightness jumps from one to the
## next: over the whole map, and in the worst tenth of it. In steps of 255.
func _calm() -> void:
	for id: String in ["storm", "frost", "beetles", "rivals", "island"]:
		for keys: int in [1, 2]:
			await _open(id, true, 1200)
			for press: int in keys:
				await _key(KEY_E)
			await _wait(0.6)
			await _film("%s %s" % [id, "4x" if keys == 1 else "16x"])


func _film(label: String) -> void:
	var before: PackedByteArray = PackedByteArray()
	var whole: PackedFloat32Array = PackedFloat32Array()
	var worst: PackedFloat32Array = PackedFloat32Array()
	var low: float = 255.0
	var high: float = 0.0
	for shot: int in 90:
		await RenderingServer.frame_post_draw
		var image: Image = get_viewport().get_texture().get_image()
		var area: Rect2i = Rect2i(_world().get_global_rect().grow(-60.0))
		image = image.get_region(area)
		image.convert(Image.FORMAT_L8)
		image.resize(32, 20, Image.INTERPOLATE_TRILINEAR)
		var now: PackedByteArray = image.get_data().slice(0, 640)
		var sum: float = 0.0
		var changes: PackedFloat32Array = PackedFloat32Array()
		for index: int in now.size():
			sum += float(now[index])
			if not before.is_empty():
				changes.append(absf(float(now[index]) - float(before[index])))
		sum /= float(now.size())
		low = minf(low, sum)
		high = maxf(high, sum)
		if not changes.is_empty():
			changes.sort()
			var total: float = 0.0
			for change: float in changes:
				total += change
			whole.append(total / float(changes.size()))
			worst.append(changes[changes.size() * 9 / 10])
		before = now
		await _wait(0.1)
	whole.sort()
	worst.sort()
	print(
		(
			"CALM %-12s swing of the whole %.1f, change mean %.2f p95 %.2f, worst tenth p95 %.1f"
			% [label, high - low, whole[45], whole[84], worst[84]]
		)
	)


func _idle_board(program: String, ticks: int = 900) -> void:
	var game: Node = get_tree().current_scene
	var rules: RuleSet = game.get("rules")
	rules.clear_unlocked()
	rules.apply_list(RuleLists.program(RuleSet.WORKER, program), false)
	var board: RulesPanel = game.call("panel")
	board.refresh()
	_step(ticks)
	await _wait(2.4)


## Where the first living rival is now.
func _foe() -> Vector2:
	var sim: ColonySim = get_tree().current_scene.call("resting_sim")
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
	if solved:
		# Magda has gone by then, the pictures are about the map.
		var hud: GameHud = get_tree().current_scene.get("_hud")
		hud.end_story()
	_step(ticks)
	await _wait(1.0)


func _step(ticks: int) -> void:
	var game: Node = get_tree().current_scene
	var runner: SimRunner = game.get("_runner")
	runner.finish()
	var sim: ColonySim = game.call("resting_sim")
	for step: int in ticks:
		if sim.outcome != ColonySim.Outcome.RUNNING:
			return
		sim.step()
	# What happened on the way was celebrated then, not now.
	var feedback: ColonyFeedback = game.get("_feedback")
	feedback.moments.look(sim, sim.take_events())
	_world().write_ants()


func _finish_run() -> void:
	_step(100000)
	await _until_result(5.0)


func _world() -> WorldView:
	return get_tree().current_scene.call("world")


func _crowd() -> void:
	await _open(Scenarios.SANDBOX_ID, true, 0)
	var sim: ColonySim = get_tree().current_scene.call("resting_sim")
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


func _big_moments() -> void:
	await _moment("food", "crumbs", func(sim: ColonySim) -> bool: return sim.delivered > 0)
	await _moment("grown", "order", func(sim: ColonySim) -> bool: return sim.hatched >= 15)
	await _moment("rival", "beetles", func(sim: ColonySim) -> bool: return sim.kills > 0)
	var falls: Callable = func(sim: ColonySim) -> bool: return sim.enemies.hills_left() < 2
	await _moment("queen", "queen", falls)
	var won: Callable = func(sim: ColonySim) -> bool: return sim.outcome != 0
	await _moment("victory", "crumbs", won, 26)
	await _moment("end", "queen", won, 26)


## Finds the tick at which something happens, then watches the game from just before it.
func _moment(label: String, id: String, happened: Callable, count: int = 12) -> void:
	var def: ScenarioDef = Scenarios.by_id(id)
	var probe: ColonySim = ColonySim.new(def, def.solved_rules())
	while probe.outcome == ColonySim.Outcome.RUNNING and not happened.call(probe):
		probe.step()
	await _open(id, true, maxi(probe.tick - 100, 0))
	var game: Node = get_tree().current_scene
	var waited: float = 0.0
	while not happened.call(game.call("resting_sim")) and waited < 8.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	await _frames(label, count, 0.12)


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
	await _key(KEY_E)
	await _measure("far 4x")
	await _key(KEY_E)
	await _measure("far 16x")
	# What a player sees: with sixty pictures a second.
	Engine.max_fps = 60
	await _measure("far 16x at 60 fps")


## The same without the effects that move only for beauty.
func _bench_simple() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await _crowd()
	Settings.set_simple_effects(true)
	await _measure("far 1x simple effects")
	_world().camera.look_at(Vector2(48.0, 30.0), 3.0)
	await _measure("near 1x simple effects")
	Settings.set_simple_effects(false)


## The real speed on a machine that draws slowly: how much of 4x is left at 25 and at 12
## pictures a second.
func _weak() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _crowd()
	await _key(KEY_E)
	for pictures: int in [25, 12, 6]:
		Engine.max_fps = pictures
		await _measure("4x at %d fps" % pictures)
	Engine.max_fps = 0


## Zoomed in only, the view that costs the graphics chip most. Short, to run versions in turns.
func _bench_near() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await _crowd()
	_world().camera.look_at(Vector2(48.0, 30.0), 3.0)
	await _measure("near 1x")
	await _measure("near 1x again")


func _measure(label: String) -> void:
	await _wait(1.5)
	var times: PackedFloat32Array = PackedFloat32Array()
	var root: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(root, true)
	var parts: Vector3 = Vector3.ZERO
	var resting: ColonySim = get_tree().current_scene.call("resting_sim")
	var first_tick: int = resting.tick
	var runner: SimRunner = get_tree().current_scene.get("_runner")
	var started: int = Time.get_ticks_usec()
	var last: int = started
	while last - started < int(BENCH_SECONDS * 1000000.0):
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		times.append(float(now - last) / 1000.0)
		parts.x += runner.batch_ms()
		parts.y += RenderingServer.viewport_get_measured_render_time_cpu(root)
		parts.z += RenderingServer.viewport_get_measured_render_time_gpu(root)
		last = now
	var total: float = 0.0
	for value: float in times:
		total += value
	var sim: ColonySim = get_tree().current_scene.call("resting_sim")
	var speed: float = float(sim.tick - first_tick) / 60.0 / (total / 1000.0)
	times.sort()
	parts /= float(times.size())
	print(
		(
			"BENCH %s parts: sim %.2f ms, draw cpu %.2f, gpu %.2f, speed %.2fx"
			% [label, parts.x, parts.y, parts.z, speed]
		)
	)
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
