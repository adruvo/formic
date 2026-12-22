class_name CardShelf
extends PanelContainer
## The shelf under the map with one card of every kind the scenario offers. When they do not
## fit on two rows it has two pages, WHEN and DO, and opens the one that fits the slot the
## player looks at.

const ROWS: int = 2
const GAP: int = 8
const PAD: float = 14.0
const PAGE_WIDTH: float = 124.0
const PAGE_KEYS: PackedStringArray = ["RULES_WHEN", "RULES_DO"]

var tiles: Dictionary[int, CardTile] = {}
var page: int = 0

var _flow: HFlowContainer
var _tabs: VBoxContainer
var _tab_buttons: Array[Button] = []
var _paged: bool = false


func _init() -> void:
	name = "Shelf"
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	add_child(row)
	_tabs = VBoxContainer.new()
	_tabs.add_theme_constant_override(&"separation", GAP)
	_tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(_tabs)
	var group: ButtonGroup = ButtonGroup.new()
	for index: int in PAGE_KEYS.size():
		var tab: Button = Button.new()
		tab.name = "Page%d" % index
		tab.theme_type_variation = &"SmallButton"
		tab.toggle_mode = true
		tab.button_group = group
		tab.text = PAGE_KEYS[index]
		tab.custom_minimum_size = Vector2(PAGE_WIDTH, 0.0)
		tab.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(show_page.bind(index))
		_tabs.add_child(tab)
		_tab_buttons.append(tab)
	_flow = HFlowContainer.new()
	_flow.alignment = FlowContainer.ALIGNMENT_CENTER
	_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_flow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_flow.add_theme_constant_override(&"h_separation", GAP)
	_flow.add_theme_constant_override(&"v_separation", GAP)
	row.add_child(_flow)
	resized.connect(_fit)


func _ready() -> void:
	var board: StyleBoxFlat = StyleBoxFlat.new()
	board.bg_color = Color("2c1c12")
	board.border_color = Color("4d3524")
	board.border_width_top = 5
	board.set_corner_radius_all(18)
	board.set_content_margin_all(PAD)
	board.content_margin_top = PAD + 2.0
	board.shadow_color = Color(0.0, 0.0, 0.0, 0.4)
	board.shadow_size = 10
	add_theme_stylebox_override(&"panel", board)


## One tile for each card, in the order WHEN, DO, TRAIL.
func fill(cards: Array[int], make_tile: Callable, fresh: Array[int]) -> void:
	for child: Node in _flow.get_children():
		_flow.remove_child(child)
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
		_flow.add_child(tile)
		tiles[card] = tile
	_fit()


func set_zoom(zoom: float) -> void:
	for tile: CardTile in tiles.values():
		tile.set_zoom(zoom)


## Opens the page with cards for a slot of this kind.
func show_kind(kind: Cards.Kind) -> void:
	show_page(0 if kind == Cards.Kind.CONDITION else 1)


func show_page(index: int) -> void:
	page = clampi(index, 0, PAGE_KEYS.size() - 1)
	for at: int in _tab_buttons.size():
		_tab_buttons[at].set_pressed_no_signal(at == page)
	for card: int in tiles:
		tiles[card].visible = not _paged or _page_of(card) == page


static func _page_of(card: int) -> int:
	return 0 if Cards.kind(card) == Cards.Kind.CONDITION else 1


## Two pages only when two rows are not enough.
func _fit() -> void:
	var tile: Vector2 = CardPainter.tile_size()
	var room: float = size.x - PAD * 2.0
	var in_row: int = maxi(int((room + float(GAP)) / (tile.x + float(GAP))), 1)
	_paged = tiles.size() > in_row * ROWS and room > 400.0
	_tabs.visible = _paged
	show_page(page)
