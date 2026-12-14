class_name RuleRow
extends PanelContainer
## One rule of the board: its number, the slots, how many ants follow it right now and the
## button that moves it up. Shows state, the RulesPanel decides.

## The player clicked or tapped the rule beside its cards.
signal pointed(rule: int)

const GAP: int = 6
const NUMBER_WIDTH: float = 22.0
const ARROW_WIDTH: float = 22.0
const METER_WIDTH: float = 62.0
const PAD_LEFT: float = 8.0

var rule: int = 0
var tiles: Array[CardTile] = []
var up: Button

var _ants: int = 0
var _share: float = 0.0
var _never: bool = false
var _lit: bool = false
var _picked: bool = false
var _meter: Control
var _style: StyleBoxFlat = StyleBoxFlat.new()


func _init(index: int, make_tile: Callable) -> void:
	rule = index
	name = "Rule%d" % rule
	_style.set_corner_radius_all(14)
	_style.content_margin_left = PAD_LEFT
	_style.content_margin_right = 6.0
	_style.content_margin_top = 3.0
	_style.content_margin_bottom = 3.0
	add_theme_stylebox_override(&"panel", _style)
	var box: HBoxContainer = HBoxContainer.new()
	box.add_theme_constant_override(&"separation", GAP)
	add_child(box)
	var number: Label = Label.new()
	number.theme_type_variation = &"SectionLabel"
	number.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	number.text = str(rule + 1)
	number.custom_minimum_size = Vector2(NUMBER_WIDTH, 0.0)
	box.add_child(number)
	for slot: int in RuleSet.STRIDE:
		if slot == RuleSet.SLOT_ACTION:
			var arrow: Control = Control.new()
			arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			arrow.custom_minimum_size = Vector2(ARROW_WIDTH, 0.0)
			arrow.draw.connect(_draw_arrow.bind(arrow))
			box.add_child(arrow)
		var tile: CardTile = make_tile.call()
		tile.rule = rule
		tile.slot = slot
		tile.name = "Slot%d_%d" % [rule, slot]
		box.add_child(tile)
		tiles.append(tile)
	_meter = Control.new()
	_meter.custom_minimum_size = Vector2(METER_WIDTH, 0.0)
	_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_meter.draw.connect(_draw_meter)
	box.add_child(_meter)
	up = Button.new()
	up.name = "Up%d" % rule
	up.theme_type_variation = &"SmallButton"
	up.custom_minimum_size = Vector2(48.0, 60.0)
	up.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	up.focus_mode = Control.FOCUS_NONE
	up.tooltip_text = "RULES_MOVE_UP"
	up.draw.connect(_draw_up)
	box.add_child(up)
	_restyle()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed():
		pointed.emit(rule)


func ants() -> int:
	return _ants


## value: a rule above always runs, so this one does not get its turn.
func set_never(value: bool) -> void:
	_never = value
	for tile: CardTile in tiles:
		tile.modulate.a = 0.42 if value else 1.0
	_meter.queue_redraw()


func is_never() -> bool:
	return _never


## The button keeps its place when it cannot be used, so the rows line up.
func set_movable(value: bool) -> void:
	up.disabled = not value
	up.modulate.a = 1.0 if value else 0.0


## Ants that follow the rule and their share of the caste.
func set_ants(ants: int, share: float) -> void:
	_ants = ants
	_share = share
	_meter.queue_redraw()


## lit: the map points out the ants of this rule. picked: the inspected ant follows it.
func set_marks(lit: bool, picked: bool) -> void:
	if lit != _lit or picked != _picked:
		_lit = lit
		_picked = picked
		_restyle()


func is_marked() -> bool:
	return _lit or _picked


func _restyle() -> void:
	_style.bg_color = (
		Color(Palette.SPOTLIGHT, 0.2) if is_marked() else Color(Palette.SURFACE_RAISED, 0.6)
	)
	_style.border_color = Color(Palette.SPOTLIGHT, 0.85)
	_style.set_border_width_all(2 if _lit else 0)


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


func _draw_up() -> void:
	var middle: Vector2 = up.size * 0.5
	up.draw_colored_polygon(
		PackedVector2Array(
			[middle + Vector2(0.0, -9.0), middle + Vector2(-10.0, 7.0), middle + Vector2(10.0, 7.0)]
		),
		Palette.TEXT
	)


## An ant, the number of ants that follow the rule and their share as a bar. A rule that
## never gets its turn says so.
func _draw_meter() -> void:
	var middle: Vector2 = _meter.size * 0.5
	if _never:
		_meter_text(tr("RULES_NEVER"), middle.y + 8.0, 22, Palette.negative())
		return
	if tiles[RuleSet.SLOT_ACTION].card == Cards.NONE:
		return
	var ink: Color = Palette.TEXT if _ants > 0 else Color(Palette.TEXT_DIM, 0.6)
	CardArt.ant(_meter, middle + Vector2(1.0, -22.0), 13.0, Color(ink, 0.8))
	_meter_text(str(_ants), middle.y + 12.0, 25, ink)
	var area: Rect2 = Rect2(Vector2(8.0, middle.y + 20.0), Vector2(_meter.size.x - 16.0, 7.0))
	_meter.draw_rect(area, Color(Palette.BACKGROUND_DEEP, 0.8))
	area.size.x *= clampf(_share, 0.0, 1.0)
	_meter.draw_rect(area, Palette.SPOTLIGHT)


func _meter_text(text: String, baseline: float, font_size: int, color: Color) -> void:
	var font: Font = get_theme_font(&"font", &"KeycapLabel")
	_meter.draw_string(
		font,
		Vector2(0.0, baseline),
		text,
		HORIZONTAL_ALIGNMENT_CENTER,
		_meter.size.x,
		font_size,
		color
	)
