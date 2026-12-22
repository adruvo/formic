extends Control
## The end of the campaign: the grown colony at rest, three sentences, what the player has
## earned, and the way back. Any button brings all of it at once.

const LINES: PackedStringArray = ["ENDING_1", "ENDING_2", "ENDING_3"]
const LINE_SECONDS: float = 2.6
const BAND: float = 330.0

var _content: Container
var _shown: Array[Control] = []
var _buttons: Array[Button] = []
var _story: Tween


func _ready() -> void:
	var backdrop: MenuBackdrop = MenuBackdrop.new()
	backdrop.name = "Backdrop"
	backdrop.def = Scenarios.ending_colony()
	backdrop.shade = 0.0
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	add_child(_band())
	var safe: Control = Control.new()
	safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(safe)
	SafeArea.keep(safe)
	_content = MarginContainer.new()
	_content.name = "Content"
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_content.add_theme_constant_override(&"margin_bottom", 40)
	safe.add_child(_content)
	var column: VBoxContainer = VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_END
	column.add_theme_constant_override(&"separation", 10)
	_content.add_child(column)
	for key: String in LINES:
		var line: Label = Parts.label(column, &"SubHeaderLabel", key)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_shown.append(line)
	var earned: Label = Parts.label(column, &"AccentLabel", _stats())
	earned.name = "Stats"
	earned.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	earned.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shown.append(earned)
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 20)
	column.add_child(row)
	_shown.append(row)
	var credits: Button = Parts.button(row, "MENU_CREDITS", false, 300.0)
	credits.name = "Credits"
	credits.pressed.connect(_on_credits)
	var back: Button = Parts.button(row, "ENDING_MAP", true, 420.0)
	back.name = "Back"
	back.pressed.connect(SceneRouter.go_to_scenarios)
	_buttons = [credits, back]
	UiOverlay.focus(back)
	_tell()


func _input(event: InputEvent) -> void:
	if _story == null or not _story.is_running() or SceneRouter.is_transitioning:
		return
	var pressed: bool = event is InputEventKey or event is InputEventJoypadButton
	pressed = pressed or event is InputEventMouseButton or event is InputEventScreenTouch
	if pressed and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		show_all()


func _unhandled_input(event: InputEvent) -> void:
	if _content.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED:
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		SceneRouter.go_to_scenarios()


## Skips the telling.
func show_all() -> void:
	if _story != null:
		_story.kill()
	for thing: Control in _shown:
		thing.modulate.a = 1.0


func _tell() -> void:
	_story = create_tween()
	_story.tween_interval(1.2)
	for thing: Control in _shown:
		thing.modulate.a = 0.0
		_story.tween_property(thing, "modulate:a", 1.0, 0.9)
		_story.tween_interval(LINE_SECONDS - 0.9 if thing is Label else 0.1)
	Audio.play_sfx(&"win")


func _stats() -> String:
	var most: int = 0
	for def: ScenarioDef in Scenarios.all():
		most += int(ScenarioScore.offers_leaf(def))
	return (
		tr("ENDING_STATS")
		. format(
			{
				"stars": ColonyProgress.total_stars(Save.data),
				"max": Scenarios.all().size() * ScenarioScore.MAX_STARS,
				"leaves": ColonyProgress.total_leaves(Save.data),
				"most": most,
			}
		)
	)


## Dark ground under the words.
func _band() -> TextureRect:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(Palette.BACKGROUND_DEEP, 0.0))
	gradient.set_color(1, Color(Palette.BACKGROUND_DEEP, 0.94))
	gradient.add_point(0.45, Color(Palette.BACKGROUND_DEEP, 0.75))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_to = Vector2(0.0, 1.0)
	var band: TextureRect = TextureRect.new()
	band.texture = texture
	band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	band.stretch_mode = TextureRect.STRETCH_SCALE
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	band.offset_top = -BAND - 120.0
	return band


func _on_credits() -> void:
	show_all()
	UiOverlay.open(_content, CreditsScreen.new(), self)
