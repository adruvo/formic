extends Node
## Scripted visual playtest. Plays the game with simulated key and gamepad events: first
## scenario won by placing a card, second lost and then won, colony map, hatchery
## purchase, resume from the save, later scenarios, the 2000 ant sandbox (with a frame
## time measurement) and the demo end. Saves a PNG after each step to out/autoplay/.
## Needs a real window (not --headless), screenshots come from the rendered viewport.
##
## Run: tools\autoplay.cmd            (or: godot --path . -- --autoplay=smoke)
## Exit code 0 means every step saw the screen it expected.

const OUT_DIR: String = "res://out/autoplay"
const SETTINGS_PATH: String = "user://autoplay_settings.cfg"
const SAVE_PATH: String = "user://autoplay_save.json"

## Scenario name from --autoplay=NAME: "smoke" plays everything, "perf" only measures the
## sandbox with 2000 ants.
var argument: String = "smoke"

var _shot_index: int = 0
var _failed: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	# Keeps Godot from importing the screenshots as project assets.
	FileAccess.open("res://out/.gdignore", FileAccess.WRITE).close()
	# Never touch the developer's real settings and save.
	for path: String in [SETTINGS_PATH, SAVE_PATH, SAVE_PATH + ".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	Settings.use_path(SETTINGS_PATH)
	Settings.set_language("en")
	Save.use_path(SAVE_PATH)
	if argument == "perf":
		await _wait(1.0)
		await _sandbox()
		SceneRouter.quit_game()
	else:
		await _smoke()
	if _failed:
		get_tree().quit(1)


func _smoke() -> void:
	await _wait(2.5)
	_expect_scene("MainMenu")
	await _shot("menu")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _shot("menu_gamepad_hints")
	await _key(KEY_UP)
	# Two inputs from launch to playing: Enter on Play starts the first scenario.
	await _key(KEY_ENTER)
	await _wait(1.6)
	_expect_scene("Game")
	await _shot("first_scenario_hint")
	# Pick the Wander card and place it with the keyboard, as a player would.
	await _key(KEY_ENTER)
	await _shot("card_held")
	await _key(KEY_ENTER)
	await _wait(2.5)
	await _shot("ants_wander")
	await _key(KEY_E)
	await _key(KEY_E)
	await _until_result(40.0)
	await _wait(1.8)
	_expect_node("ResultOverlay")
	await _shot("result_win")
	await _key(KEY_ENTER)
	await _wait(1.6)
	_expect_scene("Game")
	# Second scenario: lose first by doing nothing, read why, then win with the hints.
	await _key(KEY_ESCAPE)
	await _wait(0.5)
	_expect_node("PauseMenu")
	await _shot("pause")
	await _key(KEY_ESCAPE)
	await _key(KEY_E)
	await _key(KEY_E)
	await _until_result(60.0)
	await _wait(1.0)
	await _shot("result_loss")
	await _key(KEY_ENTER)
	await _wait(0.6)
	await _key(KEY_Q)
	await _key(KEY_Q)
	await _follow_hints("hint_card")
	await _key(KEY_E)
	await _wait(6.0)
	await _shot("homeward")
	await _key(KEY_E)
	await _until_result(60.0)
	await _wait(1.8)
	await _shot("result_homeward")
	# Map button, hatchery, buy an ant color with the stars earned.
	await _key(KEY_LEFT)
	await _key(KEY_LEFT)
	await _key(KEY_ENTER)
	await _wait(1.6)
	_expect_scene("ScenarioSelect")
	await _shot("colony_map")
	var map_scene: Node = get_tree().current_scene
	map_scene.call("open_hatchery")
	await _wait(0.6)
	_expect_node("Hatchery")
	await _key(KEY_UP)
	await _key(KEY_UP)
	await _key(KEY_UP)
	await _key(KEY_ENTER)
	await _wait(0.4)
	await _shot("hatchery_bought")
	await _key(KEY_ESCAPE)
	await _wait(0.5)
	# Resume from the save file: reload it, the menu must offer Continue.
	Save.save_game()
	Save.use_path(SAVE_PATH)
	if ColonyProgress.total_stars(Save.data) < 2:
		_fail("progress was not restored from the save")
	await _key(KEY_ESCAPE)
	await _wait(1.6)
	_expect_scene("MainMenu")
	await _shot("menu_continue")
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	await _wait(0.6)
	_expect_node("SettingsScreen")
	await _shot("settings")
	await _key(KEY_ESCAPE)
	await _wait(0.5)
	await _play_solved("scent", 1, 14.0, "scent_highway")
	await _share_dialog()
	await _order_hint()
	await _play_solved("twoifs", 1, 11.0, "twoifs_sand")
	await _play_solved("beetles", 1, 13.0, "soldiers_fight")
	await _play_solved("storm", 1, 16.2, "storm_flood")
	await _sandbox()
	SceneRouter.go_to_demo_end()
	await _wait(2.5)
	_expect_scene("DemoEnd")
	await _shot("demo_end")
	Settings.set_language("sk")
	GameSession.select("alarm")
	SceneRouter.go_to_game()
	await _wait(2.5)
	await _shot("slovak_game")
	Settings.set_language("en")
	if _failed:
		return
	print("AUTOPLAY OK: %d screenshots in %s" % [_shot_index, OUT_DIR])
	SceneRouter.quit_game()


## Opens a scenario with its reference solution on the board and lets it run.
func _play_solved(id: String, speed_steps: int, seconds: float, label: String) -> void:
	var def: ScenarioDef = Scenarios.by_id(id)
	ColonyProgress.save_rules(Save.data, id, def.solved_rules())
	GameSession.select(id)
	SceneRouter.go_to_game()
	await _wait(1.6)
	_expect_scene("Game")
	for step: int in speed_steps:
		await _key(KEY_E)
	await _wait(seconds)
	await _shot(label)
	for step: int in speed_steps:
		await _key(KEY_Q)


## Asks for help until the ladder shows the card, then places it with Enter, Enter.
func _follow_hints(label: String) -> void:
	var game: Node = get_tree().current_scene
	var ladder: HintLadder = game.call("hint_ladder")
	var panel: RulesPanel = game.call("panel")
	for step: int in 12:
		if ladder.level == HintLadder.Level.NONE:
			return
		while ladder.level < HintLadder.Level.CARD:
			await _key(KEY_H)
		if step == 0:
			await _wait(1.0)
			await _shot(label)
		panel.tray_tile(ladder.card).grab_focus()
		await _key(KEY_ENTER)
		await _key(KEY_ENTER)
	_fail("the hints did not lead to the solution")


func _share_dialog() -> void:
	var game: Node = get_tree().current_scene
	game.call("open_share")
	await _wait(0.5)
	var dialog: ShareDialog = game.call("share_dialog")
	dialog.check("FORMIC-THIS-IS-NOT-A-CODE")
	await _shot("share_bad_code")
	dialog.check(ColonyCode.encode(Scenarios.by_id("storm").solved_rules()))
	await _shot("share_good_code")
	await _key(KEY_ESCAPE)
	await _wait(0.4)


func _order_hint() -> void:
	GameSession.select("order")
	SceneRouter.go_to_game()
	await _wait(1.8)
	await _key(KEY_H)
	await _key(KEY_H)
	await _wait(1.2)
	await _shot("order_hint")


## The heaviest moment of the slice: the sandbox with a full colony. Measures frame time
## and the speed that is really reached.
func _sandbox() -> void:
	GameSession.select(Scenarios.SANDBOX_ID)
	SceneRouter.go_to_game()
	await _wait(1.6)
	var game: Node = get_tree().current_scene
	var sim: ColonySim = game.get("sim")
	sim.spawn_per_tick = 20
	sim.queue_ants(RuleSet.WORKER, 2000 - sim.colony_size())
	await _key(KEY_E)
	await _wait(20.0)
	await _key(KEY_Q)
	await _wait(1.0)
	await _shot("sandbox_2000_ants")
	await _measure(1)
	await _key(KEY_E)
	await _measure(4)
	await _key(KEY_E)
	await _measure(16)
	await _shot("sandbox_16x")
	await _key(KEY_Q)
	await _key(KEY_Q)
	for step: int in 6:
		await _wheel(Vector2(0.36, 0.5))
	await _wait(0.8)
	await _shot("sandbox_zoomed")


func _measure(chosen: int) -> void:
	await _wait(1.0)
	var sim: ColonySim = get_tree().current_scene.get("sim")
	var frames: int = 0
	var worst: int = 0
	var first_tick: int = sim.tick
	var started: int = Time.get_ticks_usec()
	var last: int = started
	while last - started < 4000000:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		worst = maxi(worst, now - last)
		last = now
		frames += 1
	var seconds: float = float(last - started) / 1000000.0
	var speed: float = float(sim.tick - first_tick) / seconds / float(ColonySim.TICKS_PER_SECOND)
	print(
		(
			"AUTOPLAY PERF: ants=%d speed=%dx real=%.1fx avg frame %.2f ms, worst %.2f ms"
			% [
				sim.alive_count,
				chosen,
				speed,
				seconds / float(frames) * 1000.0,
				float(worst) / 1000.0
			]
		)
	)


## One notch of the mouse wheel at a point given as a fraction of the screen.
func _wheel(at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_WHEEL_UP
		event.pressed = pressed
		event.position = at * Vector2(get_window().size)
		event.global_position = event.position
		Input.parse_input_event(event)
		await _wait(0.03)


## Waits until the game shows the result overlay.
func _until_result(limit_seconds: float) -> void:
	var waited: float = 0.0
	while waited < limit_seconds:
		var scene: Node = get_tree().current_scene
		if scene != null and scene.find_child("ResultOverlay", true, false) != null:
			return
		await _wait(0.25)
		waited += 0.25
	_fail("no result after %.0f s" % limit_seconds)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _key(keycode: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = pressed
		Input.parse_input_event(event)
		await _wait(0.06)
	await _wait(0.12)


func _pad(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		await _wait(0.06)
	await _wait(0.12)


func _hold(action: StringName, seconds: float) -> void:
	Input.action_press(action)
	await _wait(seconds)
	Input.action_release(action)


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	_shot_index += 1
	var file: String = "%s/%02d_%s.png" % [OUT_DIR, _shot_index, label]
	var error: Error = image.save_png(ProjectSettings.globalize_path(file))
	if error != OK:
		_fail("cannot save %s" % file)


func _expect_scene(scene_name: String) -> void:
	var scene: Node = get_tree().current_scene
	if scene == null or scene.name != scene_name:
		_fail("expected scene %s, got %s" % [scene_name, scene.name if scene != null else "null"])


func _expect_node(node_name: String) -> void:
	var scene: Node = get_tree().current_scene
	if scene == null or scene.find_child(node_name, true, false) == null:
		_fail("expected node %s on screen" % node_name)


func _fail(message: String) -> void:
	_failed = true
	printerr("AUTOPLAY FAIL: %s" % message)
