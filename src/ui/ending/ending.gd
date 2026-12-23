extends Control
## The end of the campaign. The colony lives in the old nest again, the queen and Magda say
## what there is to say, and the player lays one last card: the rule of an old scout. She
## follows it like every ant did, with the camera behind her. Nothing here has to be waited
## for: every press brings the next words.

## Where Magda stands and waits, as an offset from the nest in cells.
const WAITS: Vector2 = Vector2(-17.0, -6.0)
const SCOUT: Color = Color("d8c3a0")
const PACE: float = 1.0
const CLOSE: float = 2.3
## How calmly the camera goes to her and stays with her, per second.
const EYE_SPEED: float = 0.9
const FAREWELL_SECONDS: float = 5.0
const BAND: float = 360.0
const SPEECH_WIDTH: float = 1080.0
const CHOICES: float = 150.0

var _content: Container
var _backdrop: MenuBackdrop
var _speech: Speech
var _cards: HBoxContainer
var _earned: Label
var _row: HBoxContainer
var _back: Button
var _lines: Array[StoryLine] = Story.ending()
var _at: int = -1
var _left: float = 0.0
var _scout: int = -1
var _follows: bool = false
var _eye: Vector2 = Vector2.ZERO
var _zoom: float = MapCamera.MIN_ZOOM


func _ready() -> void:
	_backdrop = MenuBackdrop.new()
	_backdrop.name = "Backdrop"
	_backdrop.def = Scenarios.ending_colony()
	_backdrop.shade = 0.0
	_backdrop.pace = PACE
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_backdrop)
	add_child(_band())
	var safe: Control = Control.new()
	safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(safe)
	SafeArea.keep(safe)
	_content = MarginContainer.new()
	_content.name = "Content"
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_content.add_theme_constant_override(&"margin_bottom", 40)
	safe.add_child(_content)
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_END
	column.add_theme_constant_override(&"separation", 18)
	_content.add_child(column)
	_speech = Speech.new()
	_speech.custom_minimum_size = Vector2(SPEECH_WIDTH, 0.0)
	_speech.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_speech)
	# What can be pressed comes and goes under her words, and the words stay where they are.
	var choices: VBoxContainer = VBoxContainer.new()
	choices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	choices.alignment = BoxContainer.ALIGNMENT_CENTER
	choices.custom_minimum_size = Vector2(0.0, CHOICES)
	choices.add_theme_constant_override(&"separation", 12)
	column.add_child(choices)
	_build_cards(choices)
	_build_farewell(choices)
	_let_her_wait()
	Audio.play_sfx(&"win")
	advance()


func _process(delta: float) -> void:
	if _at < _lines.size() - 1:
		_left -= delta
		if _left <= 0.0:
			advance()
	elif _follows and not _row.visible:
		_left -= delta
		if _left <= 0.0:
			_show_farewell()
	_look_after_her(delta)


func _input(event: InputEvent) -> void:
	if SceneRouter.is_transitioning or _is_blocked() or _row.visible or _cards.visible:
		return
	var pressed: bool = event is InputEventKey or event is InputEventJoypadButton
	pressed = pressed or event is InputEventMouseButton or event is InputEventScreenTouch
	if pressed and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		if _follows:
			_show_farewell()
		else:
			advance()


func _unhandled_input(event: InputEvent) -> void:
	if _is_blocked():
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		SceneRouter.go_to_scenarios()


## The next words, and after the last ones the cards.
func advance() -> void:
	if _at >= _lines.size() - 1:
		return
	_at += 1
	_say(_lines[_at])
	if _at == _lines.size() - 1:
		_cards.visible = true
		var first: Button = _cards.get_child(0)
		UiOverlay.focus(first)
		if not Juice.reduced_motion:
			Juice.fade_in(_cards, 0.5)


## The last rule of the game. She does what every ant did.
func lay_last(card: int) -> void:
	if _follows:
		return
	_follows = true
	_cards.visible = false
	_left = FAREWELL_SECONDS
	Audio.play_ui(&"card_snap")
	_backdrop.colony().rules.place(RuleSet.SOLDIER, 0, RuleSet.SLOT_ACTION, card)
	_say(Story.farewell(card))


## The ant that is Magda, for tests and tools.
func scout() -> int:
	return _scout


func _is_blocked() -> bool:
	return _content.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED


func _say(line: StoryLine) -> void:
	_speech.say(line)
	_speech.sound()
	if _at < _lines.size() - 1:
		_left = _speech.reading_time()
	if not Juice.reduced_motion:
		Juice.fade_in(_speech, 0.4)


## She stands beside the road without a rule, like the very first ants of the game.
func _let_her_wait() -> void:
	var sim: ColonySim = _backdrop.colony()
	var at: Vector2 = Vector2(sim.map.nest) + WAITS
	_scout = sim.spawn_ant(RuleSet.SOLDIER, at.x, at.y)
	_eye = at
	var view: WorldView = _backdrop.view()
	view.soldier_color = SCOUT
	view.ants.soldier_color = SCOUT
	view.selected = _scout


func _look_after_her(delta: float) -> void:
	if not _follows:
		return
	var sim: ColonySim = _backdrop.colony()
	_backdrop.view().selected = _scout
	var blend: float = 1.0 - exp(-EYE_SPEED * delta)
	_eye = _eye.lerp(Vector2(sim.x[_scout], sim.y[_scout]), blend)
	if Juice.reduced_motion:
		return
	_zoom = lerpf(_zoom, CLOSE, blend * 0.5)
	_backdrop.view().camera.look_at(_eye, _zoom)


func _show_farewell() -> void:
	_earned.visible = true
	_row.visible = true
	Juice.fade_in(_row, 0.4)
	UiOverlay.focus(_back)


func _build_cards(column: VBoxContainer) -> void:
	_cards = HBoxContainer.new()
	_cards.name = "Cards"
	_cards.visible = false
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards.add_theme_constant_override(&"separation", 28)
	column.add_child(_cards)
	for card: int in Story.last_cards():
		var choice: LastCard = LastCard.new(card)
		choice.pressed.connect(lay_last.bind(card))
		_cards.add_child(choice)


func _build_farewell(column: VBoxContainer) -> void:
	_earned = Parts.label(column, &"AccentLabel", _stats())
	_earned.name = "Stats"
	_earned.visible = false
	_earned.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_earned.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_row = HBoxContainer.new()
	_row.visible = false
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override(&"separation", 20)
	column.add_child(_row)
	var credits: Button = Parts.button(_row, "MENU_CREDITS", false, 300.0)
	credits.name = "Credits"
	credits.pressed.connect(_on_credits)
	_back = Parts.button(_row, "ENDING_MAP", true, 420.0)
	_back.name = "Back"
	_back.pressed.connect(SceneRouter.go_to_scenarios)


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
	gradient.set_color(1, Color(Palette.BACKGROUND_DEEP, 0.9))
	gradient.add_point(0.5, Color(Palette.BACKGROUND_DEEP, 0.55))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_to = Vector2(0.0, 1.0)
	var band: TextureRect = TextureRect.new()
	band.texture = texture
	band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	band.stretch_mode = TextureRect.STRETCH_SCALE
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	band.offset_top = -BAND - 60.0
	return band


func _on_credits() -> void:
	UiOverlay.open(_content, CreditsScreen.new(), self)
