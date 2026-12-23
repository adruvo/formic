extends "res://tools/playtest.gd"
## Plays like somebody who has never seen the game: only the pointer, one card at a time, no
## shortcuts, and a loss before the second scenario is understood. Prints how long it takes
## until the first card changes what the colony does. Saves a PNG after each step.
##
## Run: tools\newcomer.cmd [WxH] [en|sk|en-touch|sk-touch]

var _touch: bool = false
var _at: Vector2 = Vector2.ZERO


func _ready() -> void:
	_touch = argument.ends_with("touch")
	var language: String = "sk" if argument.begins_with("sk") else "en"
	_out_dir = out_root() + "/newcomer"
	_fresh_profile(language)
	await _play()
	if _failed:
		get_tree().quit(1)
		return
	print("NEWCOMER OK: %d screenshots in %s" % [_shot_index, _out_dir])
	SceneRouter.quit_game()


func _play() -> void:
	await _wait(2.5)
	_expect_scene("MainMenu")
	await _shot("menu")
	var started: int = Time.get_ticks_msec()
	await _tap(_find("Play"))
	await _wait(1.2)
	_expect_scene("Game")
	await _shot("crumbs_first_look")
	await _wait(3.0)
	await _shot("crumbs_after_reading")
	await _drag_card(Cards.A_WANDER, 3, RuleSet.SLOT_ACTION, "crumbs_dragging")
	await _wait(0.4)
	await _shot("crumbs_dropped")
	print("NEWCOMER first card after %.1f s" % (float(Time.get_ticks_msec() - started) / 1000.0))
	await _wait(2.0)
	await _shot("crumbs_ants_react")
	await _wait(8.0)
	await _shot("crumbs_food_comes_home")
	await _tap(_find("Speed4"))
	await _until_result(60.0)
	await _wait(1.8)
	await _shot("crumbs_won")
	await _tap(_result_button())
	await _wait(1.6)
	await _shot("homeward_first_look")
	# A wrong guess first: the action without its condition.
	await _drag_card(Cards.A_GO_HOME, 2, RuleSet.SLOT_ACTION, "")
	await _wait(12.0)
	await _shot("homeward_wrong_guess")
	var world: WorldView = get_tree().current_scene.call("world")
	if not world.note().is_open():
		_fail("nobody says what is wrong with the rule")
	await _tap(_find("Speed16"))
	await _until_result(60.0)
	await _wait(1.2)
	await _shot("homeward_lost")
	await _tap(_result_button())
	await _wait(1.0)
	await _tap(_find("Speed1"))
	await _wait(1.0)
	await _shot("homeward_second_try")
	await _drag_card(Cards.C_CARRYING, 2, RuleSet.SLOT_CONDITION_A, "")
	await _wait(1.2)
	await _shot("homeward_fixed")
	await _tap(_find("Speed4"))
	await _until_result(90.0)
	await _wait(1.8)
	await _shot("homeward_won")
	await _tap(_result_button())
	await _wait(1.8)
	await _shot("highway_first_look")
	# Stuck: what the button for help gives at once.
	await _tap(_find("HintButton"))
	await _wait(1.0)
	await _shot("highway_hint")
	await _drag_card(Cards.M_LAY_A, 2, RuleSet.SLOT_MARKER, "")
	await _tap(_find("Speed4"))
	await _wait(14.0)
	await _shot("highway_trail")
	await _until_result(90.0)
	await _wait(1.8)
	await _shot("highway_won")
	await _tap(_result_button())
	await _wait(1.8)
	await _shot("scent_first_look")
	await _sandbox()


func _sandbox() -> void:
	GameSession.select(Scenarios.SANDBOX_ID)
	SceneRouter.go_to_game()
	await _wait(2.0)
	await _shot("sandbox_start")
	var sim: ColonySim = get_tree().current_scene.call("resting_sim")
	sim.spawn_per_tick = 20
	sim.queue_ants(RuleSet.WORKER, 2000 - sim.colony_size())
	await _tap(_find("Speed4"))
	await _wait(15.0)
	await _shot("sandbox_2000")
	# Which ants carry food home? Point at the rule, or tap it beside its cards.
	var number: Vector2 = _center(_find("Rule2")) * Vector2(0.0, 1.0)
	number.x = (
		_center(_find("Slot2_0")).x - 60.0 * get_viewport().get_screen_transform().get_scale().x
	)
	if _touch:
		await _press(number, true)
		await _press(number, false)
	else:
		await _move(number)
	await _wait(1.5)
	await _shot("sandbox_one_rule")


func _find(node_name: String) -> Control:
	var found: Node = get_tree().current_scene.find_child(node_name, true, false)
	if found is Control:
		return found
	_fail("no %s on the screen" % node_name)
	return null


func _result_button() -> Control:
	var overlay: Node = get_tree().current_scene.find_child("ResultOverlay", true, false)
	if overlay is ResultOverlay:
		var result: ResultOverlay = overlay
		return result.first_button()
	_fail("no result on the screen")
	return null


func _drag_card(card: int, rule: int, slot: int, label: String) -> void:
	var panel: RulesPanel = get_tree().current_scene.call("panel")
	var tile: CardTile = panel.tray_tile(card)
	var target: CardTile = panel.slot_tile(rule, slot)
	await _press(_center(tile), true)
	var start: Vector2 = _at
	for step: int in 20:
		await _move(start.lerp(_center(target), float(step + 1) / 20.0))
		if step == 12 and not label.is_empty():
			await _shot(label)
	await _press(_at, false)
	await _wait(0.1)
	if panel.rules.card_at(panel.caste_shown, rule, slot) != card:
		_fail("the card %d did not land in rule %d" % [card, rule + 1])


func _tap(target: Control) -> void:
	if target == null:
		return
	if not _touch:
		await _move(_center(target))
	await _press(_center(target), true)
	await _press(_center(target), false)
	await _wait(0.1)


## Middle of a control in window pixels, where real pointer events live.
func _center(target: Control) -> Vector2:
	return get_viewport().get_screen_transform() * target.get_global_rect().get_center()


func _press(at: Vector2, pressed: bool) -> void:
	_at = at
	if _touch:
		var finger: InputEventScreenTouch = InputEventScreenTouch.new()
		finger.position = at
		finger.pressed = pressed
		Input.parse_input_event(finger)
	else:
		var button: InputEventMouseButton = InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT
		button.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0 as MouseButtonMask
		button.position = at
		button.global_position = at
		button.pressed = pressed
		Input.parse_input_event(button)
	await _wait(0.05)


func _move(to: Vector2) -> void:
	if _touch:
		var drag: InputEventScreenDrag = InputEventScreenDrag.new()
		drag.position = to
		drag.relative = to - _at
		Input.parse_input_event(drag)
	else:
		var motion: InputEventMouseMotion = InputEventMouseMotion.new()
		motion.position = to
		motion.global_position = to
		motion.relative = to - _at
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(motion)
	_at = to
	await _wait(0.03)
