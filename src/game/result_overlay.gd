class_name ResultOverlay
extends Control
## Shown when a scenario ends: stars and rewards after a win, a short reason and a tip
## after a loss. The owner pauses the tree and opens this with UiOverlay.open().

signal next_requested
signal retry_requested
signal map_requested

var def: ScenarioDef
var won: bool = false
var stars: int = 0
var seconds: int = 0
var cards: int = 0
var deaths: int = 0
var jelly_gain: int = 0
var lose_reason: ColonySim.LoseReason = ColonySim.LoseReason.NONE
var has_next: bool = true
## Why the colony failed, in one line. Already translated.
var diagnosis: String = ""

var _panel: PanelContainer
var _first: Button
var _rank: Label
var _star_row: StarRow


func _ready() -> void:
	name = "ResultOverlay"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(Palette.BACKGROUND_DEEP, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(820.0, 0.0)
	center.add_child(_panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 14)
	_panel.add_child(column)
	var title: Label = Label.new()
	title.theme_type_variation = &"HeaderLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = "RESULT_WON" if won else "RESULT_LOST"
	column.add_child(title)
	if won:
		_build_win(column)
	else:
		_build_loss(column)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override(&"separation", 18)
	column.add_child(buttons)
	var map_button: Button = _button(buttons, "RESULT_MAP", false)
	map_button.pressed.connect(_emit.bind(map_requested))
	var retry: Button = _button(buttons, "RESULT_RETRY", not won)
	retry.pressed.connect(_emit.bind(retry_requested))
	_first = retry
	if won:
		var next: Button = _button(buttons, "RESULT_NEXT" if has_next else "RESULT_DONE", true)
		next.pressed.connect(_emit.bind(next_requested))
		_first = next
	UiOverlay.focus(_first)
	Juice.fade_in(self, 0.18)
	await get_tree().process_frame
	_panel.pivot_offset = _panel.size * 0.5
	Juice.pop(_panel, 0.26, 0.9)
	if won:
		_star_row.reveal(stars, _on_star)


func first_button() -> Button:
	return _first


## Text for the leaderboard line, filled in when the platform answers.
func show_rank(rank: int) -> void:
	if _rank != null and rank > 0:
		_rank.text = tr("RESULT_RANK").format({"cards": cards, "rank": rank})


func _build_win(column: VBoxContainer) -> void:
	_star_row = StarRow.new(84.0)
	_star_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_star_row)
	var time_ok: bool = ScenarioScore.time_star(def, float(seconds))
	var cards_ok: bool = ScenarioScore.cards_star(def, cards)
	_line(column, "RESULT_STAR_GOAL", "", true)
	var time_text: String = "%s / %s" % [_clock(seconds), _clock(def.par_time)]
	_line(column, "RESULT_STAR_TIME", time_text, time_ok)
	_line(column, "RESULT_STAR_CARDS", "%d / %d" % [cards, def.par_cards], cards_ok)
	if jelly_gain > 0:
		var jelly: Label = Label.new()
		jelly.theme_type_variation = &"AccentLabel"
		jelly.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		jelly.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		jelly.text = tr("RESULT_JELLY").format({"amount": jelly_gain})
		column.add_child(jelly)
	_rank = Label.new()
	_rank.theme_type_variation = &"DimLabel"
	_rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rank.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_rank.text = tr("RESULT_CARDS_USED").format({"cards": cards})
	column.add_child(_rank)
	if not def.unlocks.is_empty():
		var caption: Label = Label.new()
		caption.theme_type_variation = &"SectionLabel"
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.text = "RESULT_NEW_CARDS"
		column.add_child(caption)
		var row: HBoxContainer = HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		for card: int in def.unlocks:
			var tile: CardTile = CardTile.new()
			tile.card = card
			tile.in_tray = true
			tile.focus_mode = Control.FOCUS_NONE
			tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(tile)
		column.add_child(row)


func _build_loss(column: VBoxContainer) -> void:
	var keys: Dictionary[int, String] = {
		ColonySim.LoseReason.TIME: "RESULT_LOST_TIME",
		ColonySim.LoseReason.EXTINCT: "RESULT_LOST_EXTINCT",
		ColonySim.LoseReason.LOSSES: "RESULT_LOST_LOSSES",
	}
	var reason: Label = Label.new()
	reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reason.text = keys.get(lose_reason, "RESULT_LOST_TIME")
	column.add_child(reason)
	var why: PanelContainer = PanelContainer.new()
	why.theme_type_variation = &"RowPanel"
	column.add_child(why)
	var line: Label = Label.new()
	line.name = "Diagnosis"
	line.theme_type_variation = &"AccentLabel"
	line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size = Vector2(760.0, 0.0)
	line.text = diagnosis
	why.add_child(line)
	var tip: Label = Label.new()
	tip.theme_type_variation = &"DimLabel"
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.text = "RESULT_LOST_TIP"
	column.add_child(tip)


func _line(column: VBoxContainer, key: String, value: String, earned: bool) -> void:
	var row: PanelContainer = PanelContainer.new()
	row.theme_type_variation = &"RowPanel"
	var box: HBoxContainer = HBoxContainer.new()
	row.add_child(box)
	var caption: Label = Label.new()
	caption.text = key
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(caption)
	var number: Label = Label.new()
	number.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	number.text = value
	number.add_theme_color_override(
		&"font_color", Palette.positive() if earned else Palette.TEXT_DIM
	)
	box.add_child(number)
	var mark: StarRow = StarRow.new(30.0, 1)
	mark.set_filled(1 if earned else 0)
	box.add_child(mark)
	column.add_child(row)


func _clock(total: int) -> String:
	@warning_ignore("integer_division")
	return "%d:%02d" % [total / 60, total % 60]


func _button(parent: Control, text: String, primary: bool) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(220.0, 76.0)
	if primary:
		button.theme_type_variation = &"PrimaryButton"
	parent.add_child(button)
	return button


func _on_star(index: int) -> void:
	Audio.play_sfx(&"star")
	if index == stars - 1 and stars == ScenarioScore.MAX_STARS:
		Audio.play_sfx(&"win")


func _emit(what: Signal) -> void:
	if is_queued_for_deletion():
		return
	UiOverlay.close(self)
	what.emit()
