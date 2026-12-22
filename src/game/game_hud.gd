class_name GameHud
extends VBoxContainer
## The left side of the game screen: numbers on top, the map, the line of text that tells
## the player what to do, and the speed buttons. Shows state, decides nothing.

signal speed_chosen(index: int)
signal restart_pressed
signal pause_pressed
signal hint_pressed

const SPEED_LABELS: PackedStringArray = ["II", "1x", "4x", "16x"]
## Below this share of the chosen speed the real speed is shown.
const SLOW_BELOW: float = 0.9

## Longer texts than this get one line for each sentence.
const ONE_LINE: int = 52

var world: WorldView
var controls: WorldControls

var _title: Label
var _food_label: Label
var _food_bar: ProgressBar
var _time_label: Label
var _ants_label: Label
var _status: Label
var _status_chip: PanelContainer
var _strip: Label
var _real_speed: Label
var _hint_button: Button
var _speed_buttons: Array[Button] = []


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(&"separation", 8)


func build(def: ScenarioDef, speeds: PackedInt32Array) -> void:
	add_child(_build_top_bar())
	world = WorldView.new()
	world.name = "World"
	world.auto_refresh = false
	world.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(world)
	controls = WorldControls.new()
	controls.view = world
	world.add_child(controls)
	_status_chip = PanelContainer.new()
	_status_chip.name = "Status"
	_status_chip.theme_type_variation = &"RowPanel"
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = Color(Palette.BACKGROUND_DEEP, 0.72)
	back.set_corner_radius_all(14)
	back.set_content_margin_all(8.0)
	back.content_margin_left = 20.0
	back.content_margin_right = 20.0
	_status_chip.add_theme_stylebox_override(&"panel", back)
	_status_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.add_child(_status_chip)
	world.resized.connect(_place_status)
	_status = _value_label(_status_chip)
	add_child(_build_strip())
	add_child(_build_bottom_bar(def, speeds))
	_title.text = def.title_key


func food_label() -> Label:
	return _food_label


func show_speed(index: int) -> void:
	for button_index: int in _speed_buttons.size():
		_speed_buttons[button_index].set_pressed_no_signal(button_index == index)


## Honest speed: when the computer cannot keep up, the real factor stands next to the
## buttons. measured 0 means not known yet.
func show_real_speed(chosen: int, measured: float) -> void:
	var slow: bool = chosen > 1 and measured > 0.0 and measured < float(chosen) * SLOW_BELOW
	_real_speed.text = (tr("GAME_REAL_SPEED").format({"speed": "%.1f" % measured}) if slow else "")
	_real_speed.visible = slow


## text is already translated. can_help shows whether there is more help to ask for.
func show_text(text: String, can_help: bool) -> void:
	# Two sentences read better on two lines than broken somewhere in the middle.
	_strip.text = text.replace(". ", ".\n") if text.length() > ONE_LINE else text
	_hint_button.disabled = not can_help


func strip_text() -> String:
	return _strip.text


func update_numbers(sim: ColonySim) -> void:
	var def: ScenarioDef = sim.def
	if def.goal_food > 0:
		_food_label.text = "%d / %d" % [sim.stock, def.goal_food]
		_food_bar.value = sim.food_goal_progress() * 100.0
	else:
		_food_label.text = str(sim.stock)
		_food_bar.value = 100.0
	var now: int = int(sim.seconds())
	if def.time_limit > 0:
		_time_label.text = "%s / %s" % [clock(now), clock(def.time_limit)]
		var late: bool = now > def.time_limit - 30
		_time_label.add_theme_color_override(
			&"font_color", Palette.negative() if late else Palette.TEXT
		)
	else:
		_time_label.text = clock(now)
	_ants_label.text = str(sim.colony_size())
	var parts: PackedStringArray = PackedStringArray()
	if def.max_deaths > 0:
		parts.append(tr("HUD_LOSSES").format({"count": sim.deaths, "limit": def.max_deaths}))
	if def.goal_kills > 0:
		parts.append(tr("HUD_KILLS").format({"count": sim.kills, "goal": def.goal_kills}))
	var to_flood: int = sim.seconds_to_weather()
	if sim.map.flooded:
		parts.append(tr("HUD_FLOOD"))
	elif to_flood >= 0:
		parts.append(tr("HUD_FLOOD_IN").format({"seconds": to_flood}))
	_status.text = "   ".join(parts)
	_status_chip.visible = not parts.is_empty()
	_status_chip.reset_size()


func _place_status() -> void:
	_status_chip.position = world.window_rect().position + Vector2(16.0, 14.0)


## Seconds as minutes and seconds.
static func clock(total: int) -> String:
	@warning_ignore("integer_division")
	return "%d:%02d" % [total / 60, total % 60]


func _build_top_bar() -> Control:
	var bar: HBoxContainer = HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 12)
	_title = Label.new()
	_title.theme_type_variation = &"SubHeaderLabel"
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.clip_text = true
	bar.add_child(_title)
	var food_chip: HBoxContainer = _chip(bar, "HUD_FOOD")
	_food_label = _value_label(food_chip)
	_food_bar = ProgressBar.new()
	_food_bar.custom_minimum_size = Vector2(100.0, 18.0)
	_food_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_food_bar.show_percentage = false
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = Palette.BACKGROUND_DEEP
	back.set_corner_radius_all(9)
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = Palette.ACCENT
	fill.set_corner_radius_all(9)
	_food_bar.add_theme_stylebox_override(&"background", back)
	_food_bar.add_theme_stylebox_override(&"fill", fill)
	food_chip.add_child(_food_bar)
	_time_label = _value_label(_chip(bar, "HUD_TIME"))
	_ants_label = _value_label(_chip(bar, "HUD_ANTS"))
	_small_button(bar, "PauseButton", "GAME_PAUSE").pressed.connect(pause_pressed.emit)
	return bar


func _chip(bar: Control, caption_key: String) -> HBoxContainer:
	var chip: PanelContainer = PanelContainer.new()
	chip.theme_type_variation = &"RowPanel"
	var box: HBoxContainer = HBoxContainer.new()
	box.add_theme_constant_override(&"separation", 10)
	chip.add_child(box)
	var caption: Label = Label.new()
	caption.theme_type_variation = &"DimLabel"
	caption.text = caption_key
	box.add_child(caption)
	bar.add_child(chip)
	return box


func _value_label(box: Control) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = &"HudLabel"
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(label)
	return label


func _small_button(parent: Control, node_name: String, text: String) -> Button:
	var button: Button = Button.new()
	button.name = node_name
	button.theme_type_variation = &"SmallButton"
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	parent.add_child(button)
	return button


func _build_strip() -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	row.custom_minimum_size = Vector2(0.0, 84.0)
	_strip = Label.new()
	_strip.name = "Strip"
	_strip.theme_type_variation = &"AccentLabel"
	_strip.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_strip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_strip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_strip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_strip)
	_hint_button = _small_button(row, "HintButton", "GAME_HINT")
	_hint_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hint_button.custom_minimum_size = Vector2(130.0, 60.0)
	_hint_button.pressed.connect(hint_pressed.emit)
	return row


func _build_bottom_bar(def: ScenarioDef, speeds: PackedInt32Array) -> Control:
	var bar: HBoxContainer = HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 8)
	var group: ButtonGroup = ButtonGroup.new()
	for index: int in speeds.size():
		var button: Button = _small_button(bar, "Speed%d" % speeds[index], SPEED_LABELS[index])
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.toggle_mode = true
		button.button_group = group
		button.custom_minimum_size = Vector2(72.0, 52.0)
		button.pressed.connect(speed_chosen.emit.bind(index))
		_speed_buttons.append(button)
	_real_speed = Label.new()
	_real_speed.name = "RealSpeed"
	_real_speed.theme_type_variation = &"AccentLabel"
	_real_speed.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_real_speed.visible = false
	bar.add_child(_real_speed)
	_small_button(bar, "Restart", "GAME_RESTART").pressed.connect(restart_pressed.emit)
	var hints: HintBar = HintBar.new()
	var actions: Array[StringName] = [&"run_stop", &"speed_up"]
	var texts: Array[String] = ["HINT_PLAY_PAUSE", "HINT_FASTER"]
	if def.uses_soldiers:
		actions.append(&"switch_caste")
		texts.append("HINT_CASTE")
	hints.set_hints(actions, texts)
	# The hints may be wider than the room that is left (long languages): clip, never push
	# the rules panel off the screen.
	var clip: Control = Control.new()
	clip.clip_contents = true
	clip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip.custom_minimum_size = Vector2(0.0, 52.0)
	bar.add_child(clip)
	clip.add_child(hints)
	hints.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return bar
