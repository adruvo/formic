class_name IdleNote
extends Control
## The paper bubble over ants that stand still. It shows the same cards as the board: what is
## true for these ants with a tick, what their rules ask for in vain with a cross, and the rule
## to fill or change in words. Says nothing by itself, IdleWatch tells it what and when.

const CARD_SCALE: float = 0.86
const PAD: float = 18.0
const GAP: float = 10.0
const MARK: float = 15.0
const TITLE_SIZE: int = 32
const TEXT_SIZE: int = 25
const MOST_CARDS: int = 3
const LIFT: float = 26.0
## The signs over the upper rim of the map stay free.
const HEADROOM: float = 104.0
const FADE_SPEED: float = 6.0
const TICK: Color = Color("3f8f2a")
const CROSS: Color = Color("c93a26")

var reason: IdleReason

var _open: float = 0.0
var _wanted: bool = false
var _title: String = ""
var _words: String = ""
var _meant: bool = false
var _cards: PackedInt32Array = PackedInt32Array()
var _below: bool = false
var _tail: float = 0.0


func _init() -> void:
	name = "IdleNote"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## null closes the note.
func tell(why: IdleReason) -> void:
	_wanted = why != null
	if why == null:
		return
	var same: bool = reason != null and reason.key() == why.key() and reason.count == why.count
	same = same and _meant == why.meant
	_meant = why.meant
	reason = why
	if same:
		return
	_title = tr("IDLE_ONE" if why.count == 1 else "IDLE_COUNT").format({"count": why.count})
	var key: String = "IDLE_MEANT" if why.meant else _advice_key(why.advice)
	_words = tr(key).format({"rule": why.rule + 1})
	_cards = PackedInt32Array([Cards.C_CARRYING if why.carrying else Cards.C_NOT_CARRYING])
	_cards.append_array(why.unmet.slice(0, MOST_CARDS))
	if why.advice == IdleReason.Advice.NO_RULES:
		_cards.clear()
	size = _measure()
	pivot_offset = size * 0.5
	queue_redraw()


func is_open() -> bool:
	return _wanted


static func _advice_key(advice: IdleReason.Advice) -> String:
	match advice:
		IdleReason.Advice.NO_RULES:
			return "IDLE_NO_RULES"
		IdleReason.Advice.FINISH:
			return "IDLE_FINISH"
		IdleReason.Advice.CHANGE:
			return "IDLE_CHANGE"
	return "IDLE_FILL"


## at: the ant in the coordinates of the window. reach: how tall it is drawn there.
func place(at: Vector2, reach: float, room: Vector2, delta: float) -> void:
	_open = move_toward(_open, 1.0 if _wanted else 0.0, delta * FADE_SPEED)
	if Juice.reduced_motion:
		_open = 1.0 if _wanted else 0.0
	visible = _open > 0.0
	if not visible:
		return
	modulate.a = _open
	var grow: float = 1.0 if Juice.reduced_motion else 0.88 + 0.12 * sin(_open * PI * 0.5)
	scale = Vector2(grow, grow)
	var lift: float = reach + LIFT
	var below: bool = at.y - lift - size.y < HEADROOM
	var top: float = at.y + lift if below else at.y - lift - size.y
	var left: float = clampf(at.x - size.x * 0.5, 8.0, maxf(room.x - size.x - 8.0, 8.0))
	position = Vector2(left, clampf(top, 8.0, maxf(room.y - size.y - 8.0, 8.0)))
	var tail: float = clampf(at.x - left, 40.0, size.x - 40.0)
	if below != _below or absf(tail - _tail) > 0.5:
		_below = below
		_tail = tail
		queue_redraw()


static func _factor() -> float:
	return 1.3 if PhonePage.active() else 1.0


static func _card_size() -> Vector2:
	return CardPainter.TILE * CARD_SCALE * _factor()


func _measure() -> Vector2:
	var fonts: Array[Font] = _fonts()
	var left: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
	var wide: float = fonts[0].get_string_size(_title, left, -1.0, _text_size(TITLE_SIZE)).x
	wide = maxf(wide, fonts[1].get_string_size(_words, left, -1.0, _text_size(TEXT_SIZE)).x)
	var tall: float = float(_text_size(TITLE_SIZE)) + GAP + float(_text_size(TEXT_SIZE)) + 6.0
	if not _cards.is_empty():
		wide = maxf(wide, float(_cards.size()) * (_card_size().x + GAP) - GAP)
		tall += _card_size().y + GAP * 1.6
	return Vector2(wide, tall) + Vector2(PAD, PAD) * 2.0


func _text_size(plain: int) -> int:
	return roundi(float(plain) * _factor())


func _fonts() -> Array[Font]:
	return [
		get_theme_font(&"font", &"SubHeaderLabel"),
		get_theme_font(&"font", &"KeycapLabel"),
	]


func _draw() -> void:
	var paper: StyleBoxFlat = StyleBoxFlat.new()
	paper.bg_color = Palette.CARD_FACE
	paper.border_color = Palette.WAITING
	paper.set_border_width_all(4)
	paper.set_corner_radius_all(20)
	paper.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	paper.shadow_size = 12
	paper.shadow_offset = Vector2(0.0, 5.0)
	draw_style_box(paper, Rect2(Vector2.ZERO, size))
	var rim: float = 2.0 if _below else size.y - 2.0
	var tip: float = -18.0 if _below else size.y + 18.0
	var root: float = 5.0 if _below else size.y - 5.0
	draw_colored_polygon(
		[Vector2(_tail - 17.0, rim), Vector2(_tail + 17.0, rim), Vector2(_tail, tip)],
		Palette.WAITING
	)
	var inner: float = tip + (7.0 if _below else -7.0)
	draw_colored_polygon(
		[Vector2(_tail - 12.0, root), Vector2(_tail + 12.0, root), Vector2(_tail, inner)],
		Palette.CARD_FACE
	)
	var fonts: Array[Font] = _fonts()
	var y: float = PAD + float(_text_size(TITLE_SIZE)) - 4.0
	_line(fonts[0], _title, y, _text_size(TITLE_SIZE), Palette.CARD_INK)
	y += GAP + 4.0
	if not _cards.is_empty():
		_draw_cards(fonts[1], y)
		y += _card_size().y + GAP * 1.6
	_line(fonts[1], _words, y + float(_text_size(TEXT_SIZE)) - 2.0, _text_size(TEXT_SIZE), CROSS)


func _line(font: Font, text: String, y: float, font_size: int, color: Color) -> void:
	var middle: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
	draw_string(font, Vector2(0.0, y), text, middle, size.x, font_size, color.darkened(0.15))


func _draw_cards(font: Font, top: float) -> void:
	var card: Vector2 = _card_size()
	var row: float = float(_cards.size()) * (card.x + GAP) - GAP
	for index: int in _cards.size():
		var corner: Vector2 = Vector2((size.x - row) * 0.5 + float(index) * (card.x + GAP), top)
		draw_set_transform(corner)
		CardPainter.card(self, font, card, _cards[index], false, 0.0)
		mark(self, Vector2(card.x - 9.0, 9.0), index == 0, MARK * _factor())
	draw_set_transform(Vector2.ZERO)


## A round seal: true or not true.
static func mark(canvas: CanvasItem, center: Vector2, good: bool, radius: float) -> void:
	canvas.draw_circle(center, radius + 3.0, Palette.CARD_FACE, true, -1.0, true)
	canvas.draw_circle(center, radius, TICK if good else CROSS, true, -1.0, true)
	var r: float = radius * 0.45
	var thick: float = radius * 0.3
	if good:
		var points: PackedVector2Array = [
			center + Vector2(-r, 0.0), center + Vector2(-r * 0.2, r * 0.8), center + Vector2(r, -r)
		]
		canvas.draw_polyline(points, Color.WHITE, thick, true)
		return
	canvas.draw_line(center - Vector2(r, r), center + Vector2(r, r), Color.WHITE, thick, true)
	canvas.draw_line(center + Vector2(r, -r), center + Vector2(-r, r), Color.WHITE, thick, true)
