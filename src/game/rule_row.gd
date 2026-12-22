class_name RuleRow
extends PanelContainer
## One rule of the board: a plank with its number and the button that moves it up, the slots,
## and how many ants follow it right now. The more ants, the brighter its number and the faster
## the sparks from WHEN to DO. Shows state, the RulesPanel decides.

## The player clicked or tapped the rule beside its cards.
signal pointed(rule: int)

const GAP: int = 6
const NUMBER_WIDTH: float = 44.0
const ARROW_WIDTH: float = 26.0
const METER_WIDTH: float = 58.0
const PAD_LEFT: float = 6.0
const REDRAW_SECONDS: float = 0.033
const PLANK: Color = Materials.PLANK

var rule: int = 0
var panel: RulesPanel
var tiles: Array[CardTile] = []
var up: Button

var _ants: int = 0
var _share: float = 0.0
var _never: bool = false
var _lit: bool = false
var _picked: bool = false
## Ants that wait for this rule to be filled, finished or changed.
var _waiting: int = 0
var _meter: Control
var _badge: Control
var _arrow: Control
## Eased share and the way the sparks have gone.
var _heat: float = 0.0
var _travel: float = 0.0
var _redraw_in: float = 0.0
var _drawn_heat: float = -1.0
var _movable: bool = false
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
	_badge = Control.new()
	_badge.name = "Grip%d" % rule
	_badge.custom_minimum_size = Vector2(NUMBER_WIDTH, 0.0)
	_badge.mouse_filter = Control.MOUSE_FILTER_PASS
	_badge.draw.connect(_draw_badge)
	box.add_child(_badge)
	for slot: int in RuleSet.STRIDE:
		if slot == RuleSet.SLOT_ACTION:
			_arrow = Control.new()
			_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_arrow.custom_minimum_size = Vector2(ARROW_WIDTH, 0.0)
			_arrow.draw.connect(_draw_arrow)
			box.add_child(_arrow)
		var tile: CardTile = make_tile.call()
		tile.rule = rule
		tile.slot = slot
		tile.narrow = slot == RuleSet.SLOT_MARKER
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
	up.flat = true
	up.focus_mode = Control.FOCUS_NONE
	# A press on the number can also become a drag of the whole rule.
	up.mouse_filter = Control.MOUSE_FILTER_PASS
	up.tooltip_text = "RULES_MOVE_UP"
	up.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	up.draw.connect(_draw_up)
	_badge.add_child(up)
	_restyle()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed():
		pointed.emit(rule)


func _process(delta: float) -> void:
	var target: float = 0.0 if _never else sqrt(_share)
	_heat = lerpf(_heat, target, 1.0 - exp(-delta * 5.0))
	if _heat < 0.01:
		return
	_travel = fmod(_travel + delta * (0.5 + 1.6 * _heat), 1.0)
	if Juice.reduced_motion:
		_travel = 0.5
	# The sparks are small: thirty pictures a second are enough.
	_redraw_in -= delta
	if _redraw_in > 0.0:
		return
	_redraw_in = REDRAW_SECONDS
	_arrow.queue_redraw()
	if absf(_heat - _drawn_heat) > 0.02:
		_drawn_heat = _heat
		_badge.queue_redraw()


## The number is a grip: the whole rule can be carried to another place.
func _get_drag_data(at: Vector2) -> Variant:
	var data: Variant = grip(at)
	if data == null:
		return null
	var holder: Control = Control.new()
	for index: int in tiles.size():
		if tiles[index].card == Cards.NONE:
			continue
		var tile: Control = CardFlight.hang(tiles[index].card, tiles[index].size)
		tile.position = tiles[index].position - Vector2(NUMBER_WIDTH, 0.0) + tiles[index].size * 0.5
		tile.position.y = 0.0
		holder.add_child(tile)
	set_drag_preview(holder)
	Audio.play_ui(&"card_pick", 0.08)
	return data


## What a drag that starts here carries: the rule, or null.
func grip(at: Vector2) -> Variant:
	if at.x > PAD_LEFT + NUMBER_WIDTH or panel == null:
		return null
	if panel.rules.rule_is_empty(panel.caste_shown, rule):
		return null
	if panel.rules.rule_has_lock(panel.caste_shown, rule):
		return null
	return {"moved_rule": rule}


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	if panel == null or not data is Dictionary:
		return false
	var info: Dictionary = data
	var from: int = info.get("moved_rule", -1)
	return from >= 0 and panel.can_move_rule(from, rule)


func _drop_data(_at: Vector2, data: Variant) -> void:
	var info: Dictionary = data
	var from: int = info["moved_rule"]
	panel.move_rule(from, rule)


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
	_movable = value
	_badge.queue_redraw()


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


## ants wait for this rule, 0 for none.
func set_waiting(ants: int) -> void:
	if ants == _waiting:
		return
	_waiting = ants
	_restyle()
	_meter.queue_redraw()
	_badge.queue_redraw()


func waiting() -> int:
	return _waiting


func is_marked() -> bool:
	return _lit or _picked


func _restyle() -> void:
	_style.bg_color = PLANK.lerp(Palette.SPOTLIGHT, 0.22) if is_marked() else PLANK
	_style.border_color = Color(Palette.SPOTLIGHT, 0.85) if _lit else PLANK.lightened(0.14)
	_style.set_border_width_all(2 if _lit else 0)
	_style.border_width_top = 2
	if _waiting > 0:
		_style.border_color = Palette.WAITING
		_style.set_border_width_all(3)
	queue_redraw()


## Grain of the plank.
func _draw() -> void:
	var dark: Color = Color(0.0, 0.0, 0.0, 0.16)
	for line: int in 4:
		var y: float = size.y * (0.16 + 0.23 * float(line)) + float((rule * 7 + line * 5) % 9)
		var from: Vector2 = Vector2(10.0 + float((rule * 53 + line * 31) % 90), y)
		var bend: float = float((rule + line) % 3) * 3.0 - 3.0
		draw_line(from, Vector2(size.x - 12.0, y + bend), dark, 2.0, true)


## Sparks run from WHEN to DO while ants follow the rule.
func _draw_arrow() -> void:
	var middle: Vector2 = _arrow.size * 0.5
	var color: Color = Palette.TEXT_DIM.lerp(Palette.SPOTLIGHT, _heat)
	_arrow.draw_line(middle - Vector2(12.0, 0.0), middle + Vector2(5.0, 0.0), color, 4.0, true)
	_arrow.draw_colored_polygon(
		PackedVector2Array(
			[middle + Vector2(13.0, 0.0), middle + Vector2(2.0, -9.0), middle + Vector2(2.0, 9.0)]
		),
		color
	)
	if _heat < 0.05:
		return
	for spark: int in 2:
		var t: float = fmod(_travel + float(spark) * 0.5, 1.0)
		var glow: Color = Color(Palette.SPOTLIGHT, sin(t * PI) * (0.4 + 0.6 * _heat))
		_arrow.draw_circle(
			middle + Vector2(lerpf(-20.0, 20.0, t), 0.0), 3.0 + 3.0 * _heat, glow, true, -1.0, true
		)


## A round lamp with the number. It is lit while ants follow the rule.
func _draw_badge() -> void:
	var center: Vector2 = Vector2(_badge.size.x * 0.5, _badge.size.y * (0.62 if _movable else 0.5))
	var warm: Color = Color("ffc861")
	if _heat > 0.02:
		_badge.draw_circle(center, 25.0, Color(warm, 0.22 * _heat), true, -1.0, true)
	_badge.draw_circle(
		center + Vector2(0.0, 2.0), 19.0, Color(0.0, 0.0, 0.0, 0.45), true, -1.0, true
	)
	var face: Color = Color("5a3f2a").lerp(warm, _heat)
	if _waiting > 0:
		face = Palette.WAITING
	_badge.draw_circle(center, 18.0, face, true, -1.0, true)
	_badge.draw_arc(center, 17.0, PI * 1.05, PI * 1.9, 14, face.lightened(0.35), 2.0, true)
	var ink: Color = Palette.CARD_INK if _heat > 0.35 or _waiting > 0 else Palette.TEXT
	var font: Font = get_theme_font(&"font", &"SectionLabel")
	_badge.draw_string(
		font,
		Vector2(0.0, center.y + 10.0),
		str(rule + 1),
		HORIZONTAL_ALIGNMENT_CENTER,
		_badge.size.x,
		27,
		ink
	)


func _draw_up() -> void:
	if not _movable:
		return
	var tip: Vector2 = Vector2(up.size.x * 0.5, up.size.y * 0.06 + 4.0)
	var color: Color = Palette.ACCENT if up.is_hovered() else Palette.TEXT_DIM
	up.draw_colored_polygon(
		PackedVector2Array([tip, tip + Vector2(-13.0, 15.0), tip + Vector2(13.0, 15.0)]), color
	)


## An ant, the number of ants that follow the rule and their share as a bar. A rule that
## never gets its turn says so. A rule that ants wait for shows them under a question mark.
func _draw_meter() -> void:
	var middle: Vector2 = _meter.size * 0.5
	if _waiting > 0 and tiles[RuleSet.SLOT_ACTION].card == Cards.NONE:
		_meter_text("?", middle.y - 2.0, 40, Palette.WAITING)
		_meter_text(str(_waiting), middle.y + 26.0, 28, Palette.WAITING)
		return
	if _never:
		_meter_text(tr("RULES_NEVER"), middle.y + 8.0, 24, Palette.negative())
		return
	if tiles[RuleSet.SLOT_ACTION].card == Cards.NONE:
		return
	var ink: Color = Palette.TEXT if _ants > 0 else Color(Palette.TEXT, 0.55)
	CardArt.ant(_meter, middle + Vector2(1.0, -25.0), 14.0, Color(ink, 0.8))
	_meter_text(str(_ants), middle.y + 13.0, 28, ink)
	var area: Rect2 = Rect2(Vector2(6.0, middle.y + 24.0), Vector2(_meter.size.x - 12.0, 8.0))
	_meter.draw_rect(area, Color(Palette.BACKGROUND_DEEP, 0.8))
	area.size.x *= clampf(_share, 0.0, 1.0)
	_meter.draw_rect(area, Palette.SPOTLIGHT)


func _meter_text(text: String, baseline: float, font_size: int, color: Color) -> void:
	var font: Font = get_theme_font(&"font", &"KeycapLabel")
	var wide: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	# A long word gets smaller instead of losing its last letter.
	font_size = mini(font_size, floori(float(font_size) * _meter.size.x / maxf(wide, 1.0)))
	_meter.draw_string(
		font,
		Vector2(0.0, baseline),
		text,
		HORIZONTAL_ALIGNMENT_CENTER,
		_meter.size.x,
		font_size,
		color
	)
