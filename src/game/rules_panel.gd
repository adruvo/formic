class_name RulesPanel
extends PanelContainer
## The card programming board: caste tabs, the rules, a line that explains the card in focus,
## and the shelf with the cards, which the game puts under the map. Cards are placed by drag
## and drop, by click and click, or with keyboard and gamepad (accept picks a card up, accept
## on a slot puts it). Shows only the rules and slots the scenario needs, so the first boards
## are small.

signal rules_changed
signal caste_changed(caste: int)
signal share_pressed
## The player wants the board of the scenario before.
signal last_board_pressed

## Small boards have room for bigger cards.
const BIG_TILES: float = 1.14
const BIG_TILES_UP_TO_ROWS: int = 5
const BIG_TILES_UP_TO_CARDS: int = 4
## From this scenario on the board shows every rule and the share button.
const FULL_BOARD_FROM: int = 4

var rules: RuleSet
var def: ScenarioDef
var caste_shown: int = RuleSet.WORKER
## Card picked up with accept or a click, waiting for a slot. NONE when nothing is held.
var held_card: int = Cards.NONE
## The tutorial's next step: this card belongs in this slot (x rule, y slot) of the shown
## caste. Keyboard and gamepad focus goes there first.
var hint_card: int = Cards.NONE
var hint_slot: Vector2i = Vector2i.ZERO

## Tells the map which rule the player looks at.
var spotlight: RuleSpotlight = RuleSpotlight.new()
var shelf: CardShelf = CardShelf.new()
## Cards fly over everything on this layer, null for none.
var air: Control
## True when there is an earlier board to start from.
var has_last_board: bool = false

var _rows: Array[RuleRow] = []
var _slots: Array[CardTile] = []
var _tabs: Array[Button] = []
var _captions: Array[Label] = []
var _count_label: Label
var _star: StarRow
var _share: Button
var _title: Label
var _tip: Label
var _last_board: Button
var _shown_rows: int = RuleSet.MAX_RULES
var _drag_origin: CardTile
## Slot a held card was lifted from with a click, null when it comes from the tray.
var _lifted: CardTile


func _ready() -> void:
	name = "RulesPanel"
	var style: StyleBoxFlat = get_theme_stylebox(&"panel").duplicate()
	style.set_content_margin_all(12.0)
	style.bg_color = Color("22160e")
	style.set_corner_radius_all(20)
	style.shadow_size = 14
	add_theme_stylebox_override(&"panel", style)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 6)
	add_child(column)
	column.add_child(_build_header())
	column.add_child(_build_captions())
	for rule: int in RuleSet.MAX_RULES:
		var row: RuleRow = RuleRow.new(rule, _make_tile)
		row.up.pressed.connect(move_rule_up.bind(rule))
		row.panel = self
		row.pointed.connect(_on_row_pointed)
		column.add_child(row)
		_rows.append(row)
		_slots.append_array(row.tiles)
	var foot: Control = Control.new()
	foot.custom_minimum_size = Vector2(0.0, 68.0)
	column.add_child(foot)
	_tip = Label.new()
	_tip.theme_type_variation = &"DimLabel"
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_tip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tip.add_theme_constant_override(&"line_spacing", -2)
	_tip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tip.offset_left = 8.0
	foot.add_child(_tip)
	_last_board = Button.new()
	_last_board.name = "LastBoard"
	_last_board.text = "RULES_LAST"
	_last_board.theme_type_variation = &"SmallButton"
	_last_board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_last_board.pressed.connect(last_board_pressed.emit)
	foot.add_child(_last_board)
	if rules != null and def != null:
		setup(rules, def)


func setup(rule_set: RuleSet, scenario: ScenarioDef) -> void:
	rules = rule_set
	def = scenario
	if not is_node_ready():
		return
	shelf.fill(def.cards, _make_tile, def.unlocks)
	for tab: Button in _tabs:
		tab.visible = def.uses_soldiers
	# The tabs say enough and need the room.
	_title.visible = not def.uses_soldiers
	_share.visible = _is_full_board()
	_fit_board()
	show_caste(RuleSet.WORKER)
	_show_tip(Cards.NONE)


func show_caste(caste: int) -> void:
	caste_shown = clampi(caste, 0, RuleSet.CASTES - 1)
	for index: int in _tabs.size():
		_tabs[index].set_pressed_no_signal(index == caste_shown)
	spotlight.clear()
	refresh()
	caste_changed.emit(caste_shown)


## Redraws every slot from the rule set.
func refresh() -> void:
	if rules == null or def == null:
		return
	if _rows_needed() > _shown_rows:
		_fit_board()
	for tile: CardTile in _slots:
		tile.caste = caste_shown
		tile.locked = rules.is_locked(caste_shown, tile.rule, tile.slot)
		tile.inviting = held_card != Cards.NONE and takes(tile, held_card)
		tile.lifted = tile == _lifted
		# A card that hangs from the hand leaves only its shape behind.
		tile.self_modulate.a = 0.3 if tile == _drag_origin else 1.0
		tile.fillable = _has_card_for(tile.slot)
		tile.always = (
			tile.slot == RuleSet.SLOT_CONDITION_A and rules.rule_is_always(caste_shown, tile.rule)
		)
		tile.set_card(rules.card_at(caste_shown, tile.rule, tile.slot))
	for tile: CardTile in shelf.tiles.values():
		tile.lifted = tile.card == held_card and _lifted == null and _drag_origin == null
		tile.queue_redraw()
	_last_board.visible = has_last_board and rules.card_count() == 0 and held_card == Cards.NONE
	_tip.visible = not _last_board.visible
	var always: int = rules.first_always(caste_shown)
	for row: RuleRow in _rows:
		row.visible = row.rule < _shown_rows
		row.set_movable(_can_move_up(row.rule))
		var below: bool = always >= 0 and row.rule > always
		row.set_never(below and rules.rule_is_active(caste_shown, row.rule))
	var count: int = rules.card_count()
	var shown: String = str(count) if def.is_sandbox else "%d / %d" % [count, def.par_cards]
	_count_label.text = tr("RULES_CARDS").format({"count": shown})
	_star.visible = not def.is_sandbox
	_star.set_filled(1 if count <= def.par_cards else 0)


## A lifted card also fits into an empty slot of a full board: it leaves its own.
func takes(tile: CardTile, card: int) -> bool:
	if rules.can_place(caste_shown, tile.rule, tile.slot, card):
		return true
	return (
		_from_board()
		and rules.is_full()
		and not rules.is_locked(caste_shown, tile.rule, tile.slot)
		and Cards.kind(card) == RuleSet.slot_kind(tile.slot)
	)


func _from_board() -> bool:
	return _lifted != null or (_drag_origin != null and not _drag_origin.in_tray)


func tray_tile(card: int) -> CardTile:
	return shelf.tiles.get(card)


func slot_tile(rule: int, slot: int) -> CardTile:
	return _slots[rule * RuleSet.STRIDE + slot]


func up_button(rule: int) -> Button:
	return _rows[rule].up


func tab_button(caste: int) -> Button:
	return _tabs[caste]


## Puts a card into a slot of the rule set. Returns false when it does not fit.
func place_card(caste: int, rule: int, slot: int, card: int) -> bool:
	return _place(caste, rule, slot, card, null)


## origin: the tile the card flies from. Null when the hand already brought it.
func _place(caste: int, rule: int, slot: int, card: int, origin: CardTile) -> bool:
	if rules == null or not rules.place(caste, rule, slot, card):
		_refuse()
		return false
	if caste != caste_shown:
		show_caste(caste)
	refresh()
	var tile: CardTile = slot_tile(rule, slot)
	if origin == null or air == null or Juice.reduced_motion:
		_landed(tile)
	else:
		tile.arriving = true
		tile.queue_redraw()
		CardFlight.fly(
			air, card, origin.get_global_rect(), tile.get_global_rect(), _landed.bind(tile)
		)
	spotlight.changed(caste, rule)
	rules_changed.emit()
	return true


## Deals every card of the board from the shelf, one after another.
func deal() -> void:
	if air == null or Juice.reduced_motion:
		return
	var turn: int = 0
	for tile: CardTile in _slots:
		var home: CardTile = tray_tile(tile.card) if tile.card != Cards.NONE else null
		if home == null or tile.locked:
			continue
		tile.arriving = true
		tile.queue_redraw()
		var from: Rect2 = home.get_global_rect()
		var done: Callable = _landed.bind(tile)
		CardFlight.fly(air, tile.card, from, tile.get_global_rect(), done, float(turn) * 0.05)
		turn += 1


func _landed(tile: CardTile) -> void:
	tile.arriving = false
	tile.queue_redraw()
	tile.press_in()
	Audio.play_ui(&"card_snap", 0.09)
	Haptics.play(Haptics.Kind.LIGHT)


## A full board says why it takes no more cards.
func _refuse() -> void:
	Audio.play_ui(&"ui_error")
	if rules != null and rules.is_full():
		Events.toast_requested.emit(tr("RULES_FULL").format({"limit": rules.limit}))


func remove_card(caste: int, rule: int, slot: int, quiet: bool = false) -> bool:
	var card: int = rules.remove(caste, rule, slot) if rules != null else Cards.NONE
	if card == Cards.NONE:
		return false
	if not quiet:
		Audio.play_ui(&"card_remove", 0.08)
		_fly_back(card, slot_tile(rule, slot))
	refresh()
	spotlight.changed(caste, rule)
	rules_changed.emit()
	return true


func _fly_back(card: int, from: CardTile) -> void:
	var home: CardTile = tray_tile(card)
	if air != null and home != null and home.is_visible_in_tree():
		CardFlight.fly(air, card, from.get_global_rect(), home.get_global_rect(), Callable())


## A rule dragged by its number takes the place of another one, the rules between move on.
func move_rule(from: int, to: int) -> void:
	if not can_move_rule(from, to):
		Audio.play_ui(&"ui_error")
		return
	var step: int = 1 if to > from else -1
	for at: int in range(from, to, step):
		rules.swap_rules(caste_shown, at, at + step)
	Audio.play_ui(&"card_snap", 0.09)
	refresh()
	for tile: CardTile in _rows[to].tiles:
		tile.press_in()
	spotlight.changed(caste_shown, to)
	rules_changed.emit()


func can_move_rule(from: int, to: int) -> bool:
	if from == to or to < 0 or to >= _shown_rows:
		return false
	for at: int in range(mini(from, to), maxi(from, to) + 1):
		if rules.rule_has_lock(caste_shown, at):
			return false
	return true


func move_rule_up(rule: int) -> void:
	if rules != null and rules.swap_rules(caste_shown, rule, rule - 1):
		Audio.play_ui(&"card_snap", 0.09)
		refresh()
		for tile: CardTile in _rows[rule - 1].tiles:
			tile.press_in()
		spotlight.changed(caste_shown, rule - 1)
		rules_changed.emit()
	else:
		Audio.play_ui(&"ui_error")


## Shows how many ants of the shown caste follow each rule. hits comes from
## take_rule_hits(), alive is the number of living ants of that caste.
func set_activity(hits: PackedInt32Array, alive: int) -> void:
	var base: int = caste_shown * ColonySim.HIT_STRIDE
	var total: int = 0
	for rule: int in ColonySim.HIT_STRIDE:
		total += hits[base + rule]
	if total == 0:
		return
	for row: RuleRow in _rows:
		var share: float = float(hits[base + row.rule]) / float(total)
		row.set_ants(ceili(share * float(alive)), share)
	if spotlight.rule >= 0 and spotlight.caste == caste_shown:
		spotlight.ants = _rows[spotlight.rule].ants()


## Marks the rule whose ants the map points out, and the rule the inspected ant performs
## right now (-1 for none).
func set_running_rule(caste: int, rule: int) -> void:
	var picked: int = rule if caste == caste_shown else -1
	var lit: int = spotlight.rule if spotlight.is_on() and spotlight.caste == caste_shown else -1
	for row: RuleRow in _rows:
		row.set_marks(row.rule == lit, row.rule == picked)


func begin_drag(card: int, origin: CardTile = null) -> void:
	_drag_origin = origin
	_hold(card)
	_show_tip(card)


## landed: something took the card. A card dropped anywhere else leaves the board.
func end_drag(landed: bool) -> void:
	if held_card == Cards.NONE and _drag_origin == null:
		return
	var origin: CardTile = _drag_origin
	_drag_origin = null
	_hold(Cards.NONE)
	if origin != null and not origin.in_tray and not landed:
		remove_card(origin.caste, origin.rule, origin.slot)


func _input(event: InputEvent) -> void:
	# A finger is also sent as a mouse that never leaves, so only a real mouse can hover.
	if event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		var motion: InputEventMouseMotion = event
		spotlight.hovered(caste_shown, _rule_at(motion.position))
	if held_card != Cards.NONE and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		var tile: CardTile = tray_tile(held_card)
		_hold(Cards.NONE)
		Audio.play_ui(&"ui_back")
		if tile != null:
			tile.grab_focus()


## Active rule of the board under a point of the screen, -1 for none.
func _rule_at(point: Vector2) -> int:
	for row: RuleRow in _rows:
		if row.visible and row.get_global_rect().has_point(point):
			return row.rule if rules.rule_is_active(caste_shown, row.rule) else -1
	return -1


func _hold(card: int, lifted_from: CardTile = null) -> void:
	held_card = card
	_lifted = lifted_from
	refresh()


func _on_tile_activated(tile: CardTile) -> void:
	if tile.in_tray:
		if held_card == tile.card:
			_hold(Cards.NONE)
			return
		if rules.is_full() and not _fits_somewhere(tile.card):
			_refuse()
			tile.wobble()
			return
		Audio.play_ui(&"card_pick", 0.08)
		_hold(tile.card)
		tile.wobble()
		_focus_target(tile.card)
		return
	if tile == _lifted:
		# The second click on a lifted card takes it off the board.
		_hold(Cards.NONE)
		remove_card(caste_shown, tile.rule, tile.slot)
	elif held_card != Cards.NONE:
		_put_held(tile)
	elif tile.card != Cards.NONE and not tile.locked:
		Audio.play_ui(&"card_pick")
		_hold(tile.card, tile)
		tile.wobble()
	elif tile.card != Cards.NONE:
		Audio.play_ui(&"ui_error")
		tile.wobble()


## A full board still lets a card replace another one.
func _fits_somewhere(card: int) -> bool:
	for tile: CardTile in _slots:
		if rules.can_place(caste_shown, tile.rule, tile.slot, card):
			return true
	return false


func _put_held(tile: CardTile) -> void:
	var origin: CardTile = _lifted
	var from: CardTile = origin if origin != null else tray_tile(held_card)
	# A card that moves gives its place free first, so a full board can be rearranged.
	var moved: bool = origin != null and rules.is_full() and tile.card == Cards.NONE
	if moved:
		rules.remove(caste_shown, origin.rule, origin.slot)
	if not _place(caste_shown, tile.rule, tile.slot, held_card, from):
		if moved:
			rules.place(caste_shown, origin.rule, origin.slot, held_card)
		return
	_hold(Cards.NONE)
	if origin != null:
		remove_card(caste_shown, origin.rule, origin.slot, true)
		spotlight.changed(caste_shown, tile.rule)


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


func _on_row_pointed(rule: int) -> void:
	if rules.rule_is_active(caste_shown, rule):
		spotlight.focused(caste_shown, rule)


func _on_tile_hovered(tile: CardTile) -> void:
	_show_tip(tile.card)
	if tile.has_focus() and not tile.in_tray:
		shelf.show_kind(RuleSet.slot_kind(tile.slot))
	if tile.has_focus() and not tile.in_tray:
		_on_row_pointed(tile.rule)


func _show_tip(card: int) -> void:
	if card == Cards.NONE:
		_tip.text = tr("RULES_HELP")
	else:
		_tip.text = "%s: %s" % [tr(Cards.name_key(card)), tr(Cards.tip_key(card))]


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()
		_show_tip(Cards.NONE)
		for tile: CardTile in shelf.tiles.values():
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
	_share = Button.new()
	_share.name = "Share"
	_share.theme_type_variation = &"SmallButton"
	_share.text = "GAME_SHARE"
	_share.pressed.connect(share_pressed.emit)
	_star = StarRow.new(28.0, 1)
	_star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_count_label = Label.new()
	_count_label.theme_type_variation = &"DimLabel"
	_count_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(_count_label)
	header.add_child(_star)
	header.add_child(_share)
	return header


## Names the columns, so a rule can be read as a sentence: WHEN has food DO go home.
func _build_captions() -> Control:
	var line: HBoxContainer = HBoxContainer.new()
	line.name = "Captions"
	line.add_theme_constant_override(&"separation", RuleRow.GAP)
	var keys: Array[String] = ["RULES_WHEN", "RULES_DO", "RULES_TRAIL"]
	var colors: Array[Color] = [Palette.card_condition(), Palette.card_action(), Palette.trail(0)]
	var spaces: PackedFloat32Array = [RuleRow.PAD_LEFT + RuleRow.NUMBER_WIDTH, RuleRow.ARROW_WIDTH]
	for index: int in keys.size():
		if index < spaces.size():
			var space: Control = Control.new()
			space.custom_minimum_size.x = spaces[index]
			line.add_child(space)
		var caption: Label = Label.new()
		caption.theme_type_variation = &"SectionLabel"
		caption.text = keys[index]
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.add_theme_color_override(&"font_color", colors[index])
		line.add_child(caption)
		_captions.append(caption)
	return line


func _is_full_board() -> bool:
	return def.is_sandbox or def.index >= FULL_BOARD_FROM


## Rules that hold a card now or need one in the reference solution.
func _rows_needed() -> int:
	var solved: RuleSet = def.solved_rules()
	for rule: int in range(RuleSet.MAX_RULES - 1, -1, -1):
		for caste: int in RuleSet.CASTES:
			if not rules.rule_is_empty(caste, rule) or not solved.rule_is_empty(caste, rule):
				return rule + 1
	return RuleSet.MAX_RULES


## Leaves out the rules, the trail column and the buttons this scenario has no use for.
func _fit_board() -> void:
	var full: bool = _is_full_board() and _has_card_for(RuleSet.SLOT_ACTION)
	_shown_rows = RuleSet.MAX_RULES if full else _rows_needed()
	var markers: bool = _has_card_for(RuleSet.SLOT_MARKER)
	var moves: bool = false
	for rule: int in _shown_rows:
		for caste: int in RuleSet.CASTES:
			markers = markers or rules.card_at(caste, rule, RuleSet.SLOT_MARKER) != Cards.NONE
			moves = moves or _is_free_pair(caste, rule)
	var small: bool = (
		_shown_rows <= BIG_TILES_UP_TO_ROWS and def.cards.size() <= BIG_TILES_UP_TO_CARDS
	)
	var zoom: float = BIG_TILES if small else 1.0
	for tile: CardTile in _slots:
		tile.set_zoom(zoom)
	shelf.set_zoom(zoom)
	for row: RuleRow in _rows:
		row.tiles[RuleSet.SLOT_MARKER].visible = markers
		row.up.disabled = not moves
	var width: float = CardPainter.tile_size().x * zoom
	_captions[0].custom_minimum_size.x = width * 2.0 + float(RuleRow.GAP)
	_captions[1].custom_minimum_size.x = width
	_captions[2].custom_minimum_size.x = width * CardPainter.MARKER_SHARE
	_captions[2].visible = markers


func _has_card_for(slot: int) -> bool:
	for card: int in def.cards:
		if Cards.kind(card) == RuleSet.slot_kind(slot):
			return true
	return false


## True when a rule may trade places with the one above it. Two locked rules never do, and
## the soldiers' board only counts when there are soldiers.
func _is_free_pair(caste: int, rule: int) -> bool:
	if rule == 0 or (caste == RuleSet.SOLDIER and not def.uses_soldiers):
		return false
	return not rules.rule_has_lock(caste, rule) and not rules.rule_has_lock(caste, rule - 1)


func _can_move_up(rule: int) -> bool:
	return _is_free_pair(caste_shown, rule) and not rules.rule_is_empty(caste_shown, rule)
