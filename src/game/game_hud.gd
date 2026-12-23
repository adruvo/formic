class_name GameHud
extends VBoxContainer
## The left side of the game screen: the map, as large as it can be, with the numbers on small
## wooden signs over its rim. Also makes the leaf with the goal and the speed buttons, which
## the game puts beside the board, or over the map on a phone. Shows state, decides nothing.

signal speed_chosen(index: int)
signal restart_pressed
signal step_pressed
signal pause_pressed
signal hint_pressed

const SPEED_LABELS: PackedStringArray = ["II", "1x", "4x", "16x"]
## Room between the signs and the edge of the map.
const SIGN_GAP: float = 12.0
## Below this share of the chosen speed the real speed is shown.
const SLOW_BELOW: float = 0.9

## Holds the map and everything that hangs over it.
var stage: Control
var world: WorldView
var controls: WorldControls
## What the scenario asks for, with the hint button.
var goal: Control
var speed_bar: Control

var _title: Label
var _bar: HBoxContainer
var _drawer_button: Button
var _food_label: Label
var _food_bar: ProgressBar
var _time_label: Label
var _ants_label: Label
var _status: Label
var _status_chip: PanelContainer
var _strip: Label
var _real_speed: Label
var _hint_button: Button
## The key or the button of the pad that asks for a hint, on the corner of the button.
var _hint_cap: PanelContainer
var _hint_key: Label
var _speed_buttons: Array[Button] = []
var _key_hints: Control
## Magda over the lower edge of the map, null while she is silent.
var _story: StoryNote
var _shelf: CardShelf


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(&"separation", 8)


func build(def: ScenarioDef, speeds: PackedInt32Array) -> void:
	stage = Control.new()
	stage.name = "Stage"
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.custom_minimum_size = Vector2(900.0, 480.0)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	world = WorldView.new()
	world.name = "World"
	world.auto_refresh = false
	world.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.add_child(world)
	controls = WorldControls.new()
	controls.view = world
	world.add_child(controls)
	_bar = _build_top_bar()
	stage.add_child(_bar)
	_status_chip = Materials.make_sign("Status")
	stage.add_child(_status_chip)
	_status_chip.minimum_size_changed.connect(_place_signs, CONNECT_DEFERRED)
	world.resized.connect(_place_signs)
	_status = _value_label(_status_chip)
	goal = _build_strip()
	speed_bar = _build_bottom_bar(def, speeds)
	_title.text = def.title_key


## On a phone the leaf with the goal lies over the map and the shelf is a drawer over its
## lower edge, so the board has the whole height and big rows.
func build_phone(shelf: CardShelf) -> void:
	stage.add_child(goal)
	stage.add_child(shelf)
	_shelf = shelf
	shelf.is_drawer = true
	_drawer_button = _small_button(stage, "Drawer", "GAME_CARDS")
	_drawer_button.custom_minimum_size = Vector2(190.0, 84.0)
	_drawer_button.pressed.connect(shelf.set_open.bind(true))
	_drawer_button.visible = false
	shelf.opened_changed.connect(func(open: bool) -> void: _drawer_button.visible = not open)
	shelf.opened_changed.connect(func(_open: bool) -> void: _place_story())
	stage.resized.connect(_place_phone.bind(shelf))
	# The leaf is as tall as its words, which are known only after the text was laid out.
	goal.minimum_size_changed.connect(_fit_goal, CONNECT_DEFERRED)


func _fit_goal() -> void:
	goal.size = Vector2(minf(stage.size.x * 0.62, 900.0), 0.0)
	_place_signs()


func _place_phone(shelf: CardShelf) -> void:
	_fit_goal.call_deferred()
	goal.position = Vector2(SIGN_GAP + 6.0, _bar.position.y + _bar.size.y + 8.0)
	_drawer_button.position = Vector2(18.0, stage.size.y - _drawer_button.size.y - 18.0)
	shelf.place()


## A low board has no height for the line with the keys: who has all cards knows them.
func set_low(low: bool) -> void:
	_key_hints.visible = not low


## Hangs the line of help over the middle of the map's lower edge.
func hang(foot: BoardFoot) -> void:
	var area: Rect2 = world.window_rect()
	var wide: float = minf(BoardFoot.FLOATING.x, area.size.x - 220.0)
	foot.size = Vector2(wide, BoardFoot.FLOATING.y)
	foot.position = Vector2(
		area.position.x + (area.size.x - wide) * 0.5, area.end.y - foot.size.y - SIGN_GAP
	)


## Somebody speaks over the map until the player does something.
func show_story(line: StoryLine) -> void:
	end_story()
	_story = StoryNote.new()
	_story.say(line)
	stage.add_child(_story)
	# The note is as tall as its words, which are known only after the text was laid out.
	_story.minimum_size_changed.connect(_place_story, CONNECT_DEFERRED)
	world.resized.connect(_place_story, CONNECT_DEFERRED)
	_place_story()


func end_story() -> void:
	if is_instance_valid(_story):
		_story.leave()
	_story = null


func story() -> StoryNote:
	return _story if is_instance_valid(_story) else null


## The map above the words of whoever speaks.
func free_map() -> Rect2:
	var area: Rect2 = world.window_rect()
	if is_instance_valid(_story):
		area.end.y = _story.position.y
	return area


func _place_story() -> void:
	if not is_instance_valid(_story):
		return
	var area: Rect2 = world.window_rect()
	if _shelf != null and _shelf.is_open:
		area.end.y = minf(area.end.y, stage.size.y - _shelf.get_combined_minimum_size().y - 8.0)
	elif _shelf != null:
		area.end.y = minf(area.end.y, _drawer_button.position.y)
	_story.place(area)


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
	# A button that answers nothing only takes room from the words.
	_hint_button.visible = can_help
	_show_hint_key()


## The colony gets nowhere: the button that helps steps forward, once and without blinking.
func invite_hint(stuck: bool) -> void:
	var kind: StringName = &"SmallPrimaryButton" if stuck else &"SmallButton"
	if _hint_button.theme_type_variation == kind:
		return
	_hint_button.theme_type_variation = kind
	if stuck and _hint_button.is_visible_in_tree():
		_hint_button.pivot_offset = _hint_button.size * 0.5
		Juice.punch(_hint_button, 0.1, 0.3)


## Nobody guesses a key that is written nowhere. A finger needs none.
func _show_hint_key(_device: int = 0) -> void:
	var glyph: String = InputHints.glyph(&"hint")
	_hint_key.text = glyph
	_hint_cap.visible = not glyph.is_empty()
	# The key stands in front of the word, inside the button.
	_seat_hint_key()
	var room: float = _hint_cap.get_combined_minimum_size().x + 12.0 if _hint_cap.visible else 0.0
	_hint_button.custom_minimum_size.x = 112.0 + room
	_hint_button.alignment = (
		HORIZONTAL_ALIGNMENT_RIGHT if _hint_cap.visible else HORIZONTAL_ALIGNMENT_CENTER
	)


func _seat_hint_key() -> void:
	_hint_cap.reset_size()
	_hint_cap.position = Vector2(12.0, roundf((_hint_button.size.y - _hint_cap.size.y) * 0.5))


func strip_text() -> String:
	return _strip.text


## A narrow digit must not make the signs twitch: each number gets the room of its widest one.
static func _keep_width(label: Label) -> void:
	var widest: String = ""
	for index: int in label.text.length():
		widest += "0" if label.text[index].is_valid_int() else label.text[index]
	var font: Font = label.get_theme_font(&"font")
	var font_size: int = label.get_theme_font_size(&"font_size")
	var room: float = font.get_string_size(widest, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	label.custom_minimum_size.x = maxf(label.custom_minimum_size.x, ceilf(room))


## waits: the clock stands still until there is a rule.
func update_numbers(sim: ColonySim, waits: bool = false) -> void:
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
	for label: Label in [_food_label, _time_label, _ants_label]:
		_keep_width(label)
	var parts: PackedStringArray = PackedStringArray()
	if def.goal_hold:
		parts.append(tr("HUD_HOLD"))
	if def.max_deaths > 0:
		parts.append(tr("HUD_LOSSES").format({"count": sim.deaths, "limit": def.max_deaths}))
	if def.goal_kills > 0:
		parts.append(tr("HUD_KILLS").format({"count": sim.kills, "goal": def.goal_kills}))
	if def.goal_hill:
		parts.append(tr("HUD_HILLS").format({"count": sim.enemies.hills_left()}))
	if sim.spoiled > 0:
		parts.append(tr("HUD_SPOILED").format({"count": sim.spoiled}))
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
	var color: Color = Palette.negative() if alarm else Palette.TEXT
	if waits:
		parts = [tr("HUD_WAITS")]
		color = Palette.WAITING
	_status.add_theme_color_override(&"font_color", color)
	_status.text = "   ".join(parts)
	_status_chip.visible = not parts.is_empty()
	_status_chip.reset_size()


## The signs hang over the rim of the map, which can be smaller than the stage.
func _place_signs() -> void:
	var area: Rect2 = world.window_rect()
	_bar.position = area.position + Vector2(SIGN_GAP, SIGN_GAP)
	_bar.size = Vector2(area.size.x - SIGN_GAP * 2.0, _bar.get_combined_minimum_size().y)
	_status_chip.position = _bar.position + Vector2(0.0, _bar.size.y + 8.0)
	if PhonePage.active():
		# The leaf with the goal lies there, so the sign goes to its right.
		_status_chip.position = goal.position + Vector2(goal.size.x + 10.0, 0.0)
		return
	# What the scenario counts stands beside its name when there is room, so the signs cover
	# one strip of the map and not two.
	var name_sign: Control = _bar.get_child(0)
	var left: float = name_sign.position.x + name_sign.size.x + 8.0
	var needed: float = left + _status_chip.size.x + 8.0 + _numbers_width()
	if needed <= _bar.size.x:
		_status_chip.position = _bar.position + Vector2(left, 0.0)
		_status_chip.size.y = _bar.size.y


## Everything that hangs over the map and has to stay readable, in the coordinates of the map.
func signs() -> Array[Rect2]:
	var list: Array[Rect2] = []
	var over: Array[Control] = [_status_chip]
	for child: Node in _bar.get_children():
		if child is PanelContainer or child is Button:
			over.append(child)
	for child: Node in stage.get_children():
		if child is Control and child != world and child != _bar and child != _status_chip:
			over.append(child)
	for control: Control in over:
		if control.is_visible_in_tree():
			var area: Rect2 = control.get_global_rect()
			var scale_now: Vector2 = world.get_global_transform().get_scale()
			var corner: Vector2 = (area.position - world.global_position) / scale_now
			list.append(Rect2(corner, area.size))
	return list


## Everything on the right side of the strip.
func _numbers_width() -> float:
	var wide: float = 0.0
	for index: int in range(2, _bar.get_child_count()):
		wide += (_bar.get_child(index) as Control).size.x + 8.0
	return wide


## Seconds as minutes and seconds.
static func clock(total: int) -> String:
	@warning_ignore("integer_division")
	return "%d:%02d" % [total / 60, total % 60]


func _build_top_bar() -> HBoxContainer:
	var bar: HBoxContainer = HBoxContainer.new()
	bar.name = "Signs"
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_constant_override(&"separation", 8)
	var name_sign: PanelContainer = Materials.make_sign("TitleSign")
	bar.add_child(name_sign)
	_title = Label.new()
	_title.theme_type_variation = &"HudLabel"
	name_sign.add_child(_title)
	var space: Control = Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(space)
	var food_chip: HBoxContainer = _chip(bar, "HUD_FOOD", HudIcon.Kind.FOOD)
	_food_label = _value_label(food_chip)
	_food_bar = ProgressBar.new()
	_food_bar.custom_minimum_size = Vector2(84.0, 18.0)
	_food_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_food_bar.show_percentage = false
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = Color("5a4331")
	back.set_corner_radius_all(9)
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = Palette.FOOD
	fill.set_corner_radius_all(9)
	_food_bar.add_theme_stylebox_override(&"background", back)
	_food_bar.add_theme_stylebox_override(&"fill", fill)
	food_chip.add_child(_food_bar)
	_time_label = _value_label(_chip(bar, "HUD_TIME", HudIcon.Kind.TIME))
	_ants_label = _value_label(_chip(bar, "HUD_ANTS", HudIcon.Kind.ANTS))
	_small_button(bar, "PauseButton", "GAME_PAUSE").pressed.connect(pause_pressed.emit)
	return bar


func _chip(bar: Control, caption_key: String, icon: HudIcon.Kind) -> HBoxContainer:
	var chip: PanelContainer = Materials.make_sign(caption_key)
	var box: HBoxContainer = HBoxContainer.new()
	box.add_theme_constant_override(&"separation", 10)
	chip.add_child(box)
	chip.tooltip_text = caption_key
	chip.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(HudIcon.new(icon))
	bar.add_child(chip)
	return box


## A bar and an arrow: one step of a stopped colony.
func _draw_step(button: Button) -> void:
	var middle: Vector2 = button.size * 0.5
	button.draw_rect(Rect2(middle + Vector2(-11.0, -11.0), Vector2(5.0, 22.0)), Palette.TEXT)
	button.draw_colored_polygon(
		PackedVector2Array(
			[
				middle + Vector2(-1.0, -11.0),
				middle + Vector2(13.0, 0.0),
				middle + Vector2(-1.0, 11.0)
			]
		),
		Palette.TEXT
	)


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
	var leaf: StyleBoxFlat = Materials.box(Materials.LEAF, Materials.LEAF_EDGE, 14, 10.0)
	# The shape of a leaf: two round corners and two pointed ones.
	leaf.corner_radius_top_right = 46
	leaf.corner_radius_bottom_left = 46
	leaf.content_margin_left = 26.0
	leaf.content_margin_right = 26.0
	note.add_theme_stylebox_override(&"panel", leaf)
	Materials.dress(note, Materials.Kind.LEAF)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	note.add_child(row)
	_strip = Label.new()
	_strip.name = "Strip"
	_strip.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_strip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_strip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_strip.custom_minimum_size = Vector2(0.0, 76.0 if PhonePage.active() else 104.0)
	_strip.add_theme_constant_override(&"line_spacing", -1)
	row.add_child(_strip)
	_hint_button = _small_button(row, "HintButton", "GAME_HINT")
	_hint_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hint_button.custom_minimum_size = Vector2(120.0, 64.0)
	_hint_button.pressed.connect(hint_pressed.emit)
	_hint_cap = PanelContainer.new()
	_hint_cap.name = "HintKey"
	_hint_cap.theme_type_variation = &"KeycapPanel"
	_hint_cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_key = Label.new()
	_hint_key.theme_type_variation = &"KeycapLabel"
	_hint_key.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_hint_cap.add_child(_hint_key)
	_hint_button.add_child(_hint_cap)
	_hint_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_cap.custom_minimum_size = Vector2(38.0, 0.0)
	_hint_button.resized.connect(_seat_hint_key)
	Events.input_device_changed.connect(_show_hint_key)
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
		if speeds[index] == 0:
			var step: Button = _small_button(bar, "Step", "")
			step.tooltip_text = "ACTION_STEP_ONCE"
			step.custom_minimum_size = Vector2(66.0, height)
			step.pressed.connect(step_pressed.emit)
			step.draw.connect(_draw_step.bind(step))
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
	_key_hints = clip
	column.add_child(clip)
	clip.add_child(hints)
	hints.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return column
