class_name ResultOverlay
extends Control
## Shown when a scenario ends: stars, the leaf, own bests and the next goal after a win, the
## reason and the next step after a loss. The owner pauses the tree and opens this with
## UiOverlay.open().

signal next_requested
signal retry_requested
signal map_requested

var def: ScenarioDef
var won: bool = false
var stars: int = 0
var seconds: int = 0
var cards: int = 0
var losses: int = 0
## Food in the nest at the end.
var stock: int = 0
## The win cost next to no ants.
var leaf: bool = false
## Best time, cards and losses before this run, 0 (losses: -1) for none.
var best_before: Array[int] = [0, 0, -1]
var jelly_gain: int = 0
var lose_reason: ColonySim.LoseReason = ColonySim.LoseReason.NONE
var has_next: bool = true
## Why the colony failed, in one line. Already translated.
var diagnosis: String = ""
## What to change next after a loss, already translated. Empty when the board is complete.
var next_step: String = ""
## How this run went, and the attempt before it (null for none).
var run: RunLog
var run_before: RunLog
## What the old scout has to say to it, null for nothing.
var says: StoryLine
## After a loss this control stays free and bright: the board that has to be changed.
var beside: Control
## The shelf with the cards for it, free as well.
var above: Control

var _panel: PanelContainer
var _center: Container
var _dim: ColorRect
var _room: Control
var _lines: Array[Control] = []
var _leaf_mark: LeafMark
var _first: Button
var _rank: Label
var _star_row: StarRow


func _ready() -> void:
	name = "ResultOverlay"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim = ColorRect.new()
	_dim.color = Color(Palette.BACKGROUND_DEEP, 0.7)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	_center = PhonePage.frame(self)
	_room = _center.get_parent() if PhonePage.active() else _center
	resized.connect(_make_room)
	_make_room()
	_panel = PanelContainer.new()
	Materials.dress(_panel, Materials.Kind.WOOD)
	_panel.custom_minimum_size = Vector2(820.0, 0.0)
	_center.add_child(_panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 14)
	_panel.add_child(column)
	var title: Label = Label.new()
	title.theme_type_variation = &"HeaderLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = "RESULT_WON" if won else "RESULT_LOST"
	column.add_child(title)
	if says != null:
		var speech: Speech = Speech.new(true)
		column.add_child(speech)
		speech.say(says)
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
	var improve: bool = won and not _next_goal().is_empty()
	var retry: Button = _button(buttons, "RESULT_IMPROVE" if improve else "RESULT_RETRY", not won)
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
		Parts.cascade(_lines, 0.16)
		if leaf:
			_grow_leaf()


func first_button() -> Button:
	return _first


## Text for the leaderboard line, filled in when the platform answers.
func show_rank(rank: int) -> void:
	if _rank != null and rank > 0:
		_rank.visible = true
		_rank.text = tr("RESULT_RANK").format({"cards": cards, "rank": rank})


func _build_win(column: VBoxContainer) -> void:
	var medals: HBoxContainer = HBoxContainer.new()
	medals.alignment = BoxContainer.ALIGNMENT_CENTER
	medals.add_theme_constant_override(&"separation", 20)
	column.add_child(medals)
	_star_row = StarRow.new(84.0)
	medals.add_child(_star_row)
	if ScenarioScore.offers_leaf(def):
		_leaf_mark = LeafMark.new(84.0)
		_leaf_mark.pivot_offset = Vector2(42.0, 42.0)
		medals.add_child(_leaf_mark)
	var time_ok: bool = ScenarioScore.time_star(def, float(seconds), stock)
	var cards_ok: bool = ScenarioScore.cards_star(def, cards)
	var time_text: String = "%s / %s" % [GameHud.clock(seconds), GameHud.clock(def.par_time)]
	var old_time: String = GameHud.clock(best_before[0]) if best_before[0] > 0 else ""
	if def.par_stock > 0:
		_line(column, "RESULT_STAR_STOCK", "%d / %d" % [stock, def.par_stock], time_ok, "", false)
	else:
		_line(column, "RESULT_STAR_TIME", time_text, time_ok, old_time, seconds < best_before[0])
	var old_cards: String = str(best_before[1]) if best_before[1] > 0 else ""
	var cards_text: String = "%d / %d" % [cards, def.par_cards]
	_line(column, "RESULT_STAR_CARDS", cards_text, cards_ok, old_cards, cards < best_before[1])
	if ScenarioScore.offers_leaf(def):
		var old_losses: String = str(best_before[2]) if best_before[2] >= 0 else ""
		var losses_text: String = "%d / %d" % [losses, def.par_losses]
		var better: bool = losses < best_before[2]
		_line(column, "RESULT_LOSSES", losses_text, leaf, old_losses, better, true)
	# New cards need the room.
	if def.unlocks.is_empty():
		_add_chart(column)
	if jelly_gain > 0:
		_text(column, &"DimLabel", tr("RESULT_JELLY").format({"amount": jelly_gain}))
	_rank = _text(column, &"DimLabel", "")
	_rank.visible = false
	var goal: Label = _text(column, &"AccentLabel", _next_goal())
	goal.name = "NextGoal"
	goal.visible = not goal.text.is_empty()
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
	_text(column, &"DimLabel", tr(_reason_key()))
	var why: PanelContainer = PanelContainer.new()
	why.theme_type_variation = &"RowPanel"
	column.add_child(why)
	_text(why, &"AccentLabel", diagnosis).name = "Diagnosis"
	var step: String = next_step if not next_step.is_empty() else tr("RESULT_LOST_TIP")
	var line: Label = _text(column, &"Label", step)
	line.name = "NextStep"
	# Beside the board the same words stand on the leaf, still in sight.
	line.visible = next_step.is_empty() or PhonePage.active()
	_add_chart(column)


## The curve of the run. It shows when the rules worked and when nothing came in. A phone has
## no height for it.
func _add_chart(column: VBoxContainer) -> void:
	if run == null or run.points.size() < 3 or PhonePage.active():
		return
	var chart: RunChart = RunChart.new()
	chart.run = run
	chart.before = run_before
	chart.caption = tr("CHART_FOES" if RunLog.counts_foes(def) else "CHART_FOOD")
	chart.before_caption = tr("CHART_BEFORE")
	column.add_child(chart)


func _reason_key() -> String:
	match lose_reason:
		ColonySim.LoseReason.EXTINCT:
			return "RESULT_LOST_EXTINCT"
		ColonySim.LoseReason.LOSSES:
			return "RESULT_LOST_LOSSES"
	return "RESULT_LOST_TIME"


## A centered line that wraps inside the dialog. The text is already translated.
func _text(parent: Control, variation: StringName, text: String) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = variation
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(760.0, 0.0)
	label.text = text
	parent.add_child(label)
	return label


## The nearest thing to improve after a win: a missing star first, then the smallest
## program that is known to work. Empty when there is nothing left to beat.
func _next_goal() -> String:
	if not ScenarioScore.cards_star(def, cards):
		return tr("RESULT_GOAL_CARDS").format({"cards": def.par_cards})
	if not ScenarioScore.time_star(def, float(seconds), stock):
		if def.par_stock > 0:
			return tr("RESULT_GOAL_STOCK").format({"food": def.par_stock})
		return tr("RESULT_GOAL_TIME").format({"time": GameHud.clock(def.par_time)})
	if ScenarioScore.offers_leaf(def) and not leaf:
		return tr("RESULT_GOAL_LEAF").format({"count": def.par_losses})
	var lean: int = def.lean_rules().card_count()
	return tr("RESULT_GOAL_LEAN").format({"cards": lean}) if cards > lean else ""


## Leaves the space of `beside` free on the right.
func _make_room() -> void:
	if beside == null:
		return
	var right: float = beside.get_global_rect().position.x - 8.0 - size.x
	_dim.offset_right = right
	var bottom: float = 0.0
	if above != null:
		bottom = above.get_global_rect().position.y - 8.0 - size.y
	_dim.offset_bottom = bottom
	if _room != null:
		_room.offset_right = right
		_room.offset_bottom = bottom


## best is the own best before this run, "" for none.
func _line(
	column: VBoxContainer,
	key: String,
	value: String,
	earned: bool,
	best: String,
	is_better: bool,
	is_leaf: bool = false
) -> void:
	var row: PanelContainer = PanelContainer.new()
	row.theme_type_variation = &"RowPanel"
	var box: HBoxContainer = HBoxContainer.new()
	row.add_child(box)
	var caption: Label = Label.new()
	caption.text = key
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(caption)
	var own: Label = Label.new()
	own.theme_type_variation = &"AccentLabel" if is_better else &"DimLabel"
	own.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	own.text = tr("RESULT_NEW_BEST") if is_better else ""
	if not is_better and not best.is_empty():
		own.text = tr("RESULT_BEST_SHORT").format({"value": best})
	own.custom_minimum_size = Vector2(170.0, 0.0)
	box.add_child(own)
	var number: Label = Label.new()
	number.custom_minimum_size = Vector2(150.0, 0.0)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	number.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	number.text = value
	number.add_theme_color_override(
		&"font_color", Palette.positive() if earned else Palette.TEXT_DIM
	)
	box.add_child(number)
	if is_leaf:
		var green: LeafMark = LeafMark.new(33.0)
		green.earned = earned
		box.add_child(green)
	else:
		var mark: StarRow = StarRow.new(30.0, 1)
		mark.set_filled(1 if earned else 0)
		box.add_child(mark)
	column.add_child(row)
	_lines.append(row)


func _button(parent: Control, text: String, primary: bool) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(220.0, 76.0)
	PhonePage.touch(button)
	if primary:
		button.theme_type_variation = &"PrimaryButton"
	parent.add_child(button)
	return button


## The leaf opens after the last star.
func _grow_leaf() -> void:
	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_interval(0.35 + 0.44 * float(stars))
	tween.tween_callback(_leaf_mark.set.bind(&"earned", true))
	tween.tween_callback(Audio.play_sfx.bind(&"leaf"))
	tween.tween_callback(Juice.punch.bind(_leaf_mark, 0.5, 0.4))


func _on_star(index: int) -> void:
	Audio.play_sfx(&"star", 0.0, 0.9 + 0.14 * float(index))
	if index == stars - 1 and stars == ScenarioScore.MAX_STARS:
		Audio.play_sfx(&"win")


func _emit(what: Signal) -> void:
	if is_queued_for_deletion():
		return
	UiOverlay.close(self)
	what.emit()
