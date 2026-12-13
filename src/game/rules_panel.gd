class_name RulesPanel
extends PanelContainer
## The card programming board: caste tabs, six rule rows with slots, the card tray and a
## line that explains the card in focus. Cards are placed by drag and drop, by click and
## click, or with keyboard and gamepad (accept picks a card up, accept on a slot puts it).

signal rules_changed
signal caste_changed(caste: int)
signal share_pressed

const ROW_GAP: int = 6
const METER_SIZE: Vector2 = Vector2(34.0, 76.0)

var rules: RuleSet
var def: ScenarioDef
var caste_shown: int = RuleSet.WORKER
## Card picked up with accept or a click, waiting for a slot. NONE when nothing is held.
var held_card: int = Cards.NONE
## The tutorial's next step: this card belongs in this slot (x rule, y slot) of the shown
## caste. Keyboard and gamepad focus goes there first.
var hint_card: int = Cards.NONE
var hint_slot: Vector2i = Vector2i.ZERO

var _rows: Array[PanelContainer] = []
var _meters: Array[Control] = []
var _slots: Array[CardTile] = []
var _tray: Dictionary[int, CardTile] = {}
var _tabs: Array[Button] = []
var _ups: Array[Button] = []
var _count_label: Label
var _title: Label
var _tip: Label
var _tray_grid: GridContainer
var _activity: PackedFloat32Array = PackedFloat32Array()
var _running_rule: int = -1
var _drag_origin: CardTile


func _ready() -> void:
	name = "RulesPanel"
	_activity.resize(RuleSet.MAX_RULES)
	var style: StyleBoxFlat = get_theme_stylebox(&"panel").duplicate()
	style.set_content_margin_all(20.0)
	style.content_margin_top = 14.0
	style.content_margin_bottom = 14.0
	add_theme_stylebox_override(&"panel", style)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 8)
	add_child(column)
	column.add_child(_build_header())
	for rule: int in RuleSet.MAX_RULES:
		column.add_child(_build_row(rule))
	_tip = Label.new()
	_tip.theme_type_variation = &"DimLabel"
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.custom_minimum_size = Vector2(0.0, 68.0)
	_tip.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_tip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	column.add_child(_tip)
	_tray_grid = GridContainer.new()
	_tray_grid.columns = 6
	_tray_grid.add_theme_constant_override(&"h_separation", ROW_GAP)
	_tray_grid.add_theme_constant_override(&"v_separation", ROW_GAP)
	column.add_child(_tray_grid)
	if rules != null and def != null:
		setup(rules, def)


func setup(rule_set: RuleSet, scenario: ScenarioDef) -> void:
	rules = rule_set
	def = scenario
	if not is_node_ready():
		return
	for child: Node in _tray_grid.get_children():
		_tray_grid.remove_child(child)
		child.queue_free()
	_tray.clear()
	for card: int in def.cards:
		var tile: CardTile = _make_tile()
		tile.in_tray = true
		tile.card = card
		tile.name = "Tray%d" % card
		_tray_grid.add_child(tile)
		_tray[card] = tile
	for tab: Button in _tabs:
		tab.visible = def.uses_soldiers
	# The tabs say enough and need the room.
	_title.visible = not def.uses_soldiers
	show_caste(RuleSet.WORKER)
	_show_tip(Cards.NONE)


func show_caste(caste: int) -> void:
	caste_shown = clampi(caste, 0, RuleSet.CASTES - 1)
	for index: int in _tabs.size():
		_tabs[index].set_pressed_no_signal(index == caste_shown)
	_running_rule = -1
	refresh()
	caste_changed.emit(caste_shown)


## Redraws every slot from the rule set.
func refresh() -> void:
	if rules == null:
		return
	for tile: CardTile in _slots:
		tile.caste = caste_shown
		tile.locked = rules.is_locked(caste_shown, tile.rule, tile.slot)
		tile.inviting = (
			held_card != Cards.NONE
			and rules.can_place(caste_shown, tile.rule, tile.slot, held_card)
		)
		tile.set_card(rules.card_at(caste_shown, tile.rule, tile.slot))
	var text: String = tr("RULES_CARDS").format({"count": rules.card_count()})
	if def != null and def.uses_soldiers and not def.is_sandbox:
		# The tabs need the room, so the limit for the star is only a number here.
		text += " / %d" % def.par_cards
	elif def != null and not def.is_sandbox:
		text += "   " + tr("RULES_PAR").format({"par": def.par_cards})
	_count_label.text = text


func tray_tile(card: int) -> CardTile:
	return _tray.get(card)


func slot_tile(rule: int, slot: int) -> CardTile:
	return _slots[rule * RuleSet.STRIDE + slot]


func up_button(rule: int) -> Button:
	return _ups[rule]


func tab_button(caste: int) -> Button:
	return _tabs[caste]


## Puts a card into a slot of the rule set. Returns false when it does not fit.
func place_card(caste: int, rule: int, slot: int, card: int) -> bool:
	if rules == null or not rules.place(caste, rule, slot, card):
		Audio.play_ui(&"ui_error")
		return false
	Audio.play_ui(&"card_snap")
	if caste != caste_shown:
		show_caste(caste)
	refresh()
	slot_tile(rule, slot).wobble()
	rules_changed.emit()
	return true


func remove_card(caste: int, rule: int, slot: int, quiet: bool = false) -> bool:
	if rules == null or rules.remove(caste, rule, slot) == Cards.NONE:
		return false
	if not quiet:
		Audio.play_ui(&"card_remove")
	refresh()
	rules_changed.emit()
	return true


func move_rule_up(rule: int) -> void:
	if rules != null and rules.swap_rules(caste_shown, rule, rule - 1):
		Audio.play_ui(&"card_snap")
		refresh()
		rules_changed.emit()
	else:
		Audio.play_ui(&"ui_error")


## Share of the shown caste that ran each rule lately. hits comes from take_rule_hits().
func set_activity(hits: PackedInt32Array) -> void:
	var base: int = caste_shown * ColonySim.HIT_STRIDE
	var total: int = 0
	for rule: int in ColonySim.HIT_STRIDE:
		total += hits[base + rule]
	for rule: int in RuleSet.MAX_RULES:
		_activity[rule] = float(hits[base + rule]) / float(maxi(total, 1))
		_meters[rule].queue_redraw()


## Highlights the rule the inspected ant performs right now (-1 for none).
func set_running_rule(caste: int, rule: int) -> void:
	var shown: int = rule if caste == caste_shown else -1
	if shown == _running_rule:
		return
	_running_rule = shown
	for index: int in _rows.size():
		_rows[index].self_modulate = (Color(2.2, 2.6, 1.2) if index == shown else Color.WHITE)


func begin_drag(card: int, origin: CardTile = null) -> void:
	_drag_origin = origin
	_hold(card)
	_show_tip(card)


func end_drag() -> void:
	if held_card == Cards.NONE and _drag_origin == null:
		return
	var origin: CardTile = _drag_origin
	_drag_origin = null
	_hold(Cards.NONE)
	if origin != null and not origin.in_tray and not get_viewport().gui_is_drag_successful():
		remove_card(origin.caste, origin.rule, origin.slot)


func _input(event: InputEvent) -> void:
	if held_card != Cards.NONE and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		var tile: CardTile = tray_tile(held_card)
		_hold(Cards.NONE)
		Audio.play_ui(&"ui_back")
		if tile != null:
			tile.grab_focus()


func _hold(card: int) -> void:
	held_card = card
	refresh()


func _on_tile_activated(tile: CardTile) -> void:
	if tile.in_tray:
		if held_card == tile.card:
			_hold(Cards.NONE)
			return
		Audio.play_ui(&"card_pick")
		_hold(tile.card)
		tile.wobble()
		_focus_target(tile.card)
		return
	if held_card != Cards.NONE:
		var card: int = held_card
		if place_card(caste_shown, tile.rule, tile.slot, card):
			_hold(Cards.NONE)
		return
	if tile.card != Cards.NONE:
		if not remove_card(caste_shown, tile.rule, tile.slot):
			Audio.play_ui(&"ui_error")
			tile.wobble()


func _focus_target(card: int) -> void:
	if card == hint_card:
		var hinted: CardTile = slot_tile(hint_slot.x, hint_slot.y)
		if hinted.inviting:
			hinted.grab_focus()
			return
	for candidate: CardTile in _slots:
		if candidate.inviting and candidate.card == Cards.NONE:
			candidate.grab_focus()
			return


func _on_tile_hovered(tile: CardTile) -> void:
	_show_tip(tile.card)


func _show_tip(card: int) -> void:
	if card == Cards.NONE:
		_tip.text = tr("RULES_HELP")
	else:
		_tip.text = "%s: %s" % [tr(Cards.name_key(card)), tr(Cards.tip_key(card))]


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()
		_show_tip(Cards.NONE)
		for tile: CardTile in _tray.values():
			tile.queue_redraw()


func _make_tile() -> CardTile:
	var tile: CardTile = CardTile.new()
	tile.panel = self
	tile.activated.connect(_on_tile_activated)
	tile.hovered.connect(_on_tile_hovered)
	return tile


func _build_header() -> Control:
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override(&"separation", 8)
	var names: PackedStringArray = ["CASTE_WORKERS", "CASTE_SOLDIERS"]
	var group: ButtonGroup = ButtonGroup.new()
	for caste: int in RuleSet.CASTES:
		var tab: Button = Button.new()
		tab.name = "Tab%d" % caste
		tab.theme_type_variation = &"SmallButton"
		tab.toggle_mode = true
		tab.button_group = group
		tab.text = names[caste]
		tab.pressed.connect(show_caste.bind(caste))
		header.add_child(tab)
		_tabs.append(tab)
	_title = Label.new()
	_title.theme_type_variation = &"SectionLabel"
	_title.text = "RULES_TITLE"
	header.add_child(_title)
	header.move_child(_title, 0)
	var share: Button = Button.new()
	share.name = "Share"
	share.theme_type_variation = &"SmallButton"
	share.text = "GAME_SHARE"
	share.pressed.connect(share_pressed.emit)
	_count_label = Label.new()
	_count_label.theme_type_variation = &"DimLabel"
	_count_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(_count_label)
	header.add_child(share)
	return header


func _build_row(rule: int) -> Control:
	var row: PanelContainer = PanelContainer.new()
	row.name = "Rule%d" % rule
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(Palette.SURFACE_RAISED, 0.6)
	style.set_corner_radius_all(14)
	style.content_margin_left = 8.0
	style.content_margin_right = 6.0
	style.content_margin_top = 3.0
	style.content_margin_bottom = 3.0
	row.add_theme_stylebox_override(&"panel", style)
	var box: HBoxContainer = HBoxContainer.new()
	box.add_theme_constant_override(&"separation", ROW_GAP)
	row.add_child(box)
	var number: Label = Label.new()
	number.theme_type_variation = &"SectionLabel"
	number.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	number.text = str(rule + 1)
	number.custom_minimum_size = Vector2(20.0, 0.0)
	box.add_child(number)
	for slot: int in RuleSet.STRIDE:
		if slot == RuleSet.SLOT_ACTION:
			var arrow: Control = Control.new()
			arrow.custom_minimum_size = Vector2(22.0, 0.0)
			arrow.draw.connect(_draw_arrow.bind(arrow))
			box.add_child(arrow)
		var tile: CardTile = _make_tile()
		tile.rule = rule
		tile.slot = slot
		tile.name = "Slot%d_%d" % [rule, slot]
		box.add_child(tile)
		_slots.append(tile)
	var meter: Control = Control.new()
	meter.custom_minimum_size = METER_SIZE
	meter.draw.connect(_draw_meter.bind(meter, rule))
	box.add_child(meter)
	_meters.append(meter)
	var up: Button = Button.new()
	up.name = "Up%d" % rule
	up.theme_type_variation = &"SmallButton"
	up.custom_minimum_size = Vector2(40.0, 44.0)
	up.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	up.focus_mode = Control.FOCUS_NONE
	up.tooltip_text = "RULES_MOVE_UP"
	up.disabled = rule == 0
	_ups.append(up)
	up.draw.connect(_draw_up.bind(up))
	up.pressed.connect(move_rule_up.bind(rule))
	box.add_child(up)
	_rows.append(row)
	return row


func _draw_arrow(arrow: Control) -> void:
	var middle: Vector2 = arrow.size * 0.5
	var color: Color = Palette.TEXT_DIM
	arrow.draw_line(middle - Vector2(9.0, 0.0), middle + Vector2(5.0, 0.0), color, 3.0, true)
	arrow.draw_colored_polygon(
		PackedVector2Array(
			[middle + Vector2(11.0, 0.0), middle + Vector2(2.0, -7.0), middle + Vector2(2.0, 7.0)]
		),
		color
	)


func _draw_up(button: Button) -> void:
	var middle: Vector2 = button.size * 0.5
	var color: Color = Palette.TEXT_DIM if button.disabled else Palette.TEXT
	button.draw_colored_polygon(
		PackedVector2Array(
			[middle + Vector2(0.0, -8.0), middle + Vector2(-9.0, 6.0), middle + Vector2(9.0, 6.0)]
		),
		Color(color, 0.35 if button.disabled else 1.0)
	)


func _draw_meter(meter: Control, rule: int) -> void:
	var share: float = _activity[rule]
	var area: Rect2 = Rect2(Vector2(10.0, 8.0), Vector2(14.0, meter.size.y - 16.0))
	meter.draw_rect(area, Color(Palette.BACKGROUND_DEEP, 0.7))
	var filled: float = area.size.y * clampf(share, 0.0, 1.0)
	var bar: Rect2 = Rect2(
		area.position + Vector2(0.0, area.size.y - filled), Vector2(14.0, filled)
	)
	meter.draw_rect(bar, Palette.ACCENT if share > 0.0 else Palette.OUTLINE)
