extends Node
## Shared parts of the scripted playtests: a fresh profile, simulated keys, gamepad, mouse
## and finger, screenshots, and checks of what is on the screen.

const SETTINGS_PATH: String = "user://autoplay_settings.cfg"
const SAVE_PATH: String = "user://autoplay_save.json"

## Value of the command line flag that started the tool.
var argument: String = ""

var _out_dir: String = out_root() + "/autoplay"
var _shot_index: int = 0
var _failed: bool = false


## Where pictures go: the folder in FORMIC_OUT (another drive, for example) or out/.
static func out_root() -> String:
	var chosen: String = OS.get_environment("FORMIC_OUT").replace("\\", "/")
	return chosen if not chosen.is_empty() else "res://out"


## Starts with empty settings and an empty save, never with the developer's own ones.
func _fresh_profile(language: String) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_exact_window()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out_dir))
	# Keeps Godot from importing the screenshots as project assets.
	if out_root() == "res://out":
		FileAccess.open("res://out/.gdignore", FileAccess.WRITE).close()
	for path: String in [SETTINGS_PATH, SAVE_PATH, SAVE_PATH + ".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	Settings.use_path(SETTINGS_PATH)
	Settings.set_language(language)
	Save.use_path(SAVE_PATH)


## A window as large as the screen loses the height of its title bar. With --size=WxH pictures
## are taken at exactly that size, so such a window goes without its frame.
func _exact_window() -> void:
	var size: String = DevTools.argument(OS.get_cmdline_user_args(), "--size")
	var sides: PackedStringArray = size.split("x")
	if sides.size() != 2:
		return
	var asked: Vector2i = Vector2i(int(sides[0]), int(sides[1]))
	var window: Window = get_window()
	var room: Vector2i = DisplayServer.screen_get_usable_rect().size
	if (asked.x < room.x and asked.y < room.y) or window.mode != Window.MODE_WINDOWED:
		return
	window.borderless = true
	window.position = DisplayServer.screen_get_position()
	window.size = asked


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
	# On a slow machine a fade takes longer than planned, and a fade swallows every key.
	while SceneRouter.is_transitioning:
		await get_tree().process_frame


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


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	_shot_index += 1
	var file: String = "%s/%02d_%s.png" % [_out_dir, _shot_index, label]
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
