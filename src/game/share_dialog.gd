class_name ShareDialog
extends Control
## Share a rule program: copy the code of this board, or paste a code and load it. Works
## with the clipboard, so nobody has to type on a gamepad or a phone. Every text is checked
## by ColonyCode before anything on the board changes.

## The player wants this program on the board.
signal loaded(rules: RuleSet)
signal closed

var rules: RuleSet
var def: ScenarioDef

var _field: LineEdit
var _message: Label
var _load: Button
var _copy: Button
var _found: RuleSet


func _ready() -> void:
	name = "ShareDialog"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(Palette.BACKGROUND_DEEP, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(1180.0, 0.0)
	center.add_child(panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 14)
	panel.add_child(column)
	_label(column, "SHARE_TITLE", &"HeaderLabel")
	_label(column, "SHARE_MINE", &"SectionLabel")
	var mine: PanelContainer = PanelContainer.new()
	mine.theme_type_variation = &"RowPanel"
	column.add_child(mine)
	var code: Label = _label(mine, "", &"HudLabel")
	code.name = "Code"
	code.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	code.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	code.text = ColonyCode.encode(rules)
	_copy = _button(column, "Copy", "SHARE_COPY", true)
	_copy.pressed.connect(_on_copy)
	_label(column, "SHARE_OTHER", &"SectionLabel")
	_field = LineEdit.new()
	_field.name = "Field"
	_field.placeholder_text = "FORMIC-...."
	_field.max_length = ColonyCode.MAX_INPUT
	_field.custom_minimum_size = Vector2(0.0, 64.0)
	_field.text_changed.connect(check)
	column.add_child(_field)
	_message = _label(column, "SHARE_HELP", &"DimLabel")
	_message.name = "Message"
	_message.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_message.text = tr("SHARE_HELP")
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.custom_minimum_size = Vector2(0.0, 72.0)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override(&"separation", 16)
	column.add_child(buttons)
	_button(buttons, "Paste", "SHARE_PASTE", false).pressed.connect(_on_paste)
	_load = _button(buttons, "Load", "SHARE_LOAD", true)
	_load.disabled = true
	_load.pressed.connect(_on_load)
	_button(buttons, "Close", "COMMON_BACK", false).pressed.connect(close)
	UiOverlay.focus(_copy)
	Juice.fade_in(self, 0.14)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		Audio.play_ui(&"ui_back")
		close()


func close() -> void:
	if is_queued_for_deletion():
		return
	UiOverlay.close(self)
	closed.emit()


func can_load() -> bool:
	return not _load.disabled


## Checks a text that claims to be a colony code and says what is in it.
func check(text: String) -> void:
	_found = ColonyCode.decode(text)
	_load.disabled = _found == null
	if text.strip_edges().is_empty():
		_say("SHARE_HELP", {}, Palette.TEXT_DIM)
	elif _found == null:
		_say("SHARE_BAD", {}, Palette.negative())
	else:
		var trial: RuleSet = rules.copy()
		var castes: int = RuleSet.CASTES if def.uses_soldiers else 1
		var skipped: int = trial.apply_shared(_found, def.cards, castes)
		var values: Dictionary = {"cards": _found.card_count(), "skipped": skipped}
		_say("SHARE_GOOD" if skipped == 0 else "SHARE_PARTLY", values, Palette.positive())


func _say(key: String, values: Dictionary, color: Color) -> void:
	_message.text = tr(key).format(values)
	_message.add_theme_color_override(&"font_color", color)


func _on_copy() -> void:
	DisplayServer.clipboard_set(ColonyCode.encode(rules))
	Audio.play_ui(&"ui_confirm")
	_copy.text = "SHARE_COPIED"


func _on_paste() -> void:
	_field.text = DisplayServer.clipboard_get().strip_edges().left(ColonyCode.MAX_INPUT)
	check(_field.text)
	if can_load():
		UiOverlay.focus(_load)
	else:
		Audio.play_ui(&"ui_error")


func _on_load() -> void:
	if _found == null:
		return
	loaded.emit(_found)
	close()


func _label(parent: Control, text: String, variation: StringName) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = variation
	label.text = text
	parent.add_child(label)
	return label


func _button(parent: Control, node_name: String, text: String, primary: bool) -> Button:
	var button: Button = Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size = Vector2(300.0, 68.0)
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if primary:
		button.theme_type_variation = &"PrimaryButton"
	parent.add_child(button)
	return button
