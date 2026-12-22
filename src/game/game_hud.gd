class_name GameHud
extends VBoxContainer
## The left side of the game screen: numbers on top and the map. Also makes the note with the
## goal and the speed buttons, which the game puts beside the board. Shows state, decides
## nothing.

signal speed_chosen(index: int)
signal restart_pressed
signal pause_pressed
signal hint_pressed

const SPEED_LABELS: PackedStringArray = ["II", "1x", "4x", "16x"]
## Below this share of the chosen speed the real speed is shown.
const SLOW_BELOW: float = 0.9

var world: WorldView
var controls: WorldControls
## What the scenario asks for, with the hint button.
var goal: Control
var speed_bar: Control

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
	goal = _build_strip()
	speed_bar = _build_bottom_bar(def, speeds)
	_title.text = def.title_key
	_fit_title()


## A long title beside the numbers gets smaller letters instead of losing its end.
func _fit_title() -> void:
	var font: Font = _title.get_theme_font(&"font")
	var font_size: int = get_theme_font_size(&"font_size", &"SubHeaderLabel")
	while font_size > 24:
		var width: float = (
			font.get_string_size(tr(_title.text), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		)
		if width <= _title.size.x:
			break
		font_size -= 1
	# Changing the size lays the label out again and comes back here.
	if font_size != _title.get_theme_font_size(&"font_size"):
		_title.add_theme_font_size_override(&"font_size", font_size)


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


## text is already translated. can_help shows whether there is more help to ask for.
func show_text(text: String, can_help: bool) -> void:
	_strip.text = text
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
	if def.goal_hill:
		parts.append(tr("HUD_HILLS").format({"count": sim.enemies.hills_left()}))
	if sim.bridged > 0:
		parts.append(tr("HUD_BRIDGED").format({"count": sim.bridged}))
	var frosty: bool = def.frost_period > 0
	var seconds: int = sim.seconds_to_weather()
	var danger: bool = sim.freezing or sim.map.flooded
	if danger:
		parts.append(tr("HUD_FROST" if frosty else "HUD_FLOOD"))
	elif seconds >= 0:
		parts.append(tr("HUD_FROST_IN" if frosty else "HUD_FLOOD_IN").format({"seconds": seconds}))
	var alarm: bool = danger or (seconds >= 0 and seconds <= ColonySim.STORM_WARNING_SECONDS)
	_status.add_theme_color_override(&"font_color", Palette.negative() if alarm else Palette.TEXT)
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
	_title.resized.connect(_fit_title)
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
	var note: PanelContainer = PanelContainer.new()
	note.name = "Goal"
	var paper: StyleBoxFlat = StyleBoxFlat.new()
	paper.bg_color = Color("2f2415")
	paper.border_color = Palette.ACCENT
	paper.border_width_left = 7
	paper.set_corner_radius_all(14)
	paper.set_content_margin_all(12.0)
	paper.content_margin_left = 20.0
	note.add_theme_stylebox_override(&"panel", paper)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	note.add_child(row)
	_strip = Label.new()
	_strip.name = "Strip"
	_strip.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_strip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_strip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_strip.custom_minimum_size = Vector2(0.0, 108.0)
	_strip.add_theme_constant_override(&"line_spacing", -1)
	row.add_child(_strip)
	_hint_button = _small_button(row, "HintButton", "GAME_HINT")
	_hint_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hint_button.custom_minimum_size = Vector2(120.0, 64.0)
	_hint_button.pressed.connect(hint_pressed.emit)
	return note


func _build_bottom_bar(def: ScenarioDef, speeds: PackedInt32Array) -> Control:
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 6)
	var bar: HBoxContainer = HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 8)
	column.add_child(bar)
	var group: ButtonGroup = ButtonGroup.new()
	var height: float = 84.0 if PhonePage.active() else 60.0
	for index: int in speeds.size():
		var button: Button = _small_button(bar, "Speed%d" % speeds[index], SPEED_LABELS[index])
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.toggle_mode = true
		button.button_group = group
		button.custom_minimum_size = Vector2(84.0, height)
		button.pressed.connect(speed_chosen.emit.bind(index))
		_speed_buttons.append(button)
	_real_speed = Label.new()
	_real_speed.name = "RealSpeed"
	_real_speed.theme_type_variation = &"AccentLabel"
	_real_speed.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_real_speed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_real_speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_real_speed.clip_text = true
	bar.add_child(_real_speed)
	var again: Button = _small_button(bar, "Restart", "GAME_RESTART")
	again.custom_minimum_size.y = height
	again.pressed.connect(restart_pressed.emit)
	var hints: HintBar = HintBar.new()
	var actions: Array[StringName] = [&"run_stop", &"speed_up"]
	var texts: Array[String] = ["HINT_PLAY_PAUSE", "HINT_FASTER"]
	if def.uses_soldiers:
		actions.append(&"switch_caste")
		texts.append("HINT_CASTE")
	hints.set_hints(actions, texts)
	# The hints may be wider than the room that is left (long languages): clip, never push
	# the board wider.
	var clip: Control = Control.new()
	clip.clip_contents = true
	clip.custom_minimum_size = Vector2(0.0, 44.0)
	clip.visible = not PhonePage.active()
	column.add_child(clip)
	clip.add_child(hints)
	hints.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return column
