class_name CardShelf
extends PanelContainer
## The shelf under the map with one card of every kind the scenario offers, always in the same
## two rows: WHEN above, DO and TRAIL below. All of them are in sight; when there are many the
## cards get smaller, and when that is not enough the game lets the shelf run under the board
## as well (rows_for), so the map never pays for a long shelf. On a phone the shelf is a drawer
## over the lower edge of the map: it opens when a card is needed and goes away when the map
## is touched.

signal opened_changed(open: bool)

const GAP: int = 6
const PAD: float = 10.0
const LABEL_WIDTH: float = 74.0
## Sizes the cards may have, the biggest that needs the fewest rows wins.
const ZOOMS: PackedFloat32Array = [1.0, 0.92, 0.84, 0.78]
const GROUP_KEYS: PackedStringArray = ["RULES_WHEN", "RULES_DO"]
const SLIDE_SECONDS: float = 0.2

var tiles: Dictionary[int, CardTile] = {}
## On a phone the board puts its line of help here.
var top: VBoxContainer
var is_drawer: bool = false
var is_open: bool = true

var _groups: Array[HFlowContainer] = []
var _signs: Array[Label] = []
var _most: float = 1.0
var _fitted_for: float = 0.0
var _slide: Tween


func _init() -> void:
	name = "Shelf"
	top = VBoxContainer.new()
	top.add_theme_constant_override(&"separation", GAP)
	add_child(top)
	for index: int in GROUP_KEYS.size():
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 10)
		top.add_child(row)
		var label: Label = Label.new()
		label.theme_type_variation = &"SectionLabel"
		label.text = GROUP_KEYS[index]
		label.custom_minimum_size = Vector2(LABEL_WIDTH, 0.0)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var tint: Color = Palette.card_condition() if index == 0 else Palette.card_action()
		label.add_theme_color_override(&"font_color", tint)
		row.add_child(label)
		_signs.append(label)
		var flow: HFlowContainer = HFlowContainer.new()
		flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		flow.add_theme_constant_override(&"h_separation", GAP)
		flow.add_theme_constant_override(&"v_separation", GAP)
		row.add_child(flow)
		_groups.append(flow)
	resized.connect(_fit)


func _ready() -> void:
	var board: StyleBoxFlat = Materials.box(Materials.SOIL, Materials.SOIL.darkened(0.4), 16, PAD)
	board.content_margin_top = PAD + 8.0
	add_theme_stylebox_override(&"panel", board)
	Materials.dress(self, Materials.Kind.SOIL)


## One tile for each card, in the order WHEN, DO, TRAIL.
func fill(cards: Array[int], make_tile: Callable, fresh: Array[int]) -> void:
	for flow: HFlowContainer in _groups:
		for child: Node in flow.get_children():
			flow.remove_child(child)
			child.queue_free()
	tiles.clear()
	var sorted: Array[int] = cards.duplicate()
	sorted.sort()
	for card: int in sorted:
		var tile: CardTile = make_tile.call()
		tile.in_tray = true
		tile.card = card
		tile.fresh = fresh.has(card)
		tile.name = "Tray%d" % card
		_groups[_group_of(card)].add_child(tile)
		tiles[card] = tile
	for index: int in _groups.size():
		(_groups[index].get_parent() as Control).visible = _groups[index].get_child_count() > 0
	_fitted_for = 0.0
	_fit()


## most: the biggest size the cards may have.
func set_zoom(most: float) -> void:
	_most = most
	_fitted_for = 0.0
	_fit()


func set_open(open: bool) -> void:
	if not is_drawer or open == is_open:
		return
	is_open = open
	place(true)
	opened_changed.emit(open)


## Puts the drawer at the lower edge of its parent, or just below it when it is closed.
func place(glide: bool = false) -> void:
	if not is_drawer or not is_inside_tree():
		return
	var room: Vector2 = get_parent_area_size()
	var width: float = room.x - 24.0
	size = Vector2(width, get_combined_minimum_size().y)
	var goal: Vector2 = Vector2(12.0, room.y - (size.y + 8.0 if is_open else -12.0))
	if _slide != null:
		_slide.kill()
	visible = true
	if not glide or Juice.reduced_motion:
		position = goal
		visible = is_open
		return
	_slide = create_tween()
	_slide.tween_property(self, "position", goal, SLIDE_SECONDS).set_trans(Tween.TRANS_CUBIC)
	if not is_open:
		_slide.tween_callback(hide)


## Rows a shelf of this width needs for the cards at the smallest size that is still readable.
static func rows_for(cards: PackedInt32Array, width: float) -> int:
	var counts: PackedInt32Array = [0, 0]
	for card: int in cards:
		counts[_group_of(card)] += 1
	var in_row: int = _in_row(width, ZOOMS[ZOOMS.size() - 1])
	return ceili(float(counts[0]) / float(in_row)) + ceili(float(counts[1]) / float(in_row))


## Cards of a size that stand side by side on a shelf of this width.
static func _in_row(width: float, zoom: float) -> int:
	var room: float = width - PAD * 2.0 - LABEL_WIDTH - 10.0 + float(GAP)
	return maxi(floori(room / (CardPainter.tile_size().x * zoom + float(GAP))), 1)


static func _group_of(card: int) -> int:
	return 0 if Cards.kind(card) == Cards.Kind.CONDITION else 1


## The biggest cards for which the groups need the fewest rows.
func _fit() -> void:
	if tiles.is_empty() or size.x < 200.0 or absf(size.x - _fitted_for) < 1.0:
		return
	_fitted_for = size.x
	var best: float = ZOOMS[0]
	var fewest: int = 99
	for zoom: float in ZOOMS:
		var rows: int = 0
		for flow: HFlowContainer in _groups:
			var in_row: int = _in_row(size.x, zoom * _most)
			rows += ceili(float(flow.get_child_count()) / float(in_row))
		if rows < fewest:
			fewest = rows
			best = zoom
	for tile: CardTile in tiles.values():
		tile.set_zoom(best * _most)
	if is_drawer:
		place.call_deferred()
