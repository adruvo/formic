class_name AntNote
extends Control
## The paper bubble near ants that stand still or that a rule leads nowhere. It shows the same
## cards as the board and one line of words, and points at one of the ants without covering
## them. Says nothing by itself, IdleWatch and TroubleWatch tell the game what and when.

const CARD_SCALE: float = 0.8
const PAD: float = 18.0
const GAP: float = 10.0
const MARK: float = 15.0
const TITLE_SIZE: int = 32
const TEXT_SIZE: int = 25
## Longer words go on in a second line.
const WIDEST: float = 520.0
const FADE_SPEED: float = 6.0
## Seconds between two looks for a better place, and how fast it goes there.
const LOOK_EVERY: float = 0.8
const GLIDE: float = 5.0
const TAIL: float = 15.0
const TICK: Color = Color("3f8f2a")
const CROSS: Color = Color("c93a26")

var notice: AntNotice

var _open: float = 0.0
var _wanted: bool = false
var _tip: Vector2 = Vector2.ZERO
var _goal: Vector2 = Vector2.ZERO
var _look_in: float = 0.0


func _init() -> void:
	name = "AntNote"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## null closes the note.
func tell(what: AntNotice) -> void:
	_wanted = what != null
	if what == null:
		return
	var same: bool = notice != null and notice.id == what.id
	notice = what
	if same:
		return
	var before: Vector2 = size
	size = _measure()
	if size != before:
		_look_in = 0.0
	queue_redraw()


func is_open() -> bool:
	return _wanted


## True when place() needs to know again where everything is.
func looks_for_place() -> bool:
	return _wanted and _look_in <= 0.0


## A new place, found by NotePlace. Straight there while the note is closed.
func move_to(at: Vector2) -> void:
	_look_in = LOOK_EVERY
	_goal = at
	if _open <= 0.0:
		position = at


## The place it has, an empty rect while it is closed.
func rest_area() -> Rect2:
	return Rect2(_goal, size) if _open > 0.0 else Rect2()


## at: the ant in the coordinates of the window. reach: how tall it is drawn there.
func follow(at: Vector2, reach: float, delta: float) -> void:
	_look_in -= delta
	_open = move_toward(_open, 1.0 if _wanted else 0.0, delta * FADE_SPEED)
	if Juice.reduced_motion:
		_open = 1.0 if _wanted else 0.0
	visible = _open > 0.0
	if not visible:
		return
	modulate.a = _open
	position = position.lerp(_goal, 1.0 if Juice.reduced_motion else minf(delta * GLIDE, 1.0))
	var from: Vector2 = at.clamp(position, position + size)
	var way: float = from.distance_to(at)
	var tip: Vector2 = from.lerp(at, maxf(way - reach, 0.0) / maxf(way, 1.0)) - position
	if tip.distance_squared_to(_tip) > 1.0:
		_tip = tip
		queue_redraw()


static func _factor() -> float:
	return 1.18 if PhonePage.active() else 1.0


static func _card_size() -> Vector2:
	return CardPainter.TILE * CARD_SCALE


func _measure() -> Vector2:
	var fonts: Array[Font] = _fonts()
	var left: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
	var wide: float = fonts[0].get_string_size(notice.title, left, -1.0, _text_size(TITLE_SIZE)).x
	var small: int = _text_size(TEXT_SIZE)
	var line: float = fonts[1].get_string_size(notice.words, left, -1.0, small).x
	if line > WIDEST * _factor():
		# Two lines of about the same length look better than a long and a short one.
		line = maxf(line * 0.56, WIDEST * 0.6)
	wide = maxf(wide, line)
	var tall: float = float(_text_size(TITLE_SIZE)) + GAP + 4.0
	if not notice.cards.is_empty():
		wide = maxf(wide, float(notice.cards.size()) * (_card_size().x + GAP) - GAP)
		tall += _card_size().y + GAP * 1.6
	# A little air, or a rounded pixel throws the last word into a line nobody counted.
	wide = ceilf(wide) + 6.0
	tall += _words_height(wide - 2.0)
	return Vector2(wide, ceilf(tall)) + Vector2(PAD, PAD) * 2.0


func _words_height(wide: float) -> float:
	var middle: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
	var small: int = _text_size(TEXT_SIZE)
	return _fonts()[1].get_multiline_string_size(notice.words, middle, wide, small).y


func _text_size(plain: int) -> int:
	return roundi(float(plain) * _factor())


func _fonts() -> Array[Font]:
	return [
		get_theme_font(&"font", &"SubHeaderLabel"),
		get_theme_font(&"font", &"KeycapLabel"),
	]


func _draw() -> void:
	if notice == null:
		return
	_draw_tail(TAIL, 0.0, Palette.WAITING)
	var paper: StyleBoxFlat = StyleBoxFlat.new()
	paper.bg_color = Palette.CARD_FACE
	paper.border_color = Palette.WAITING
	paper.set_border_width_all(4)
	paper.set_corner_radius_all(20)
	paper.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	paper.shadow_size = 12
	paper.shadow_offset = Vector2(0.0, 5.0)
	draw_style_box(paper, Rect2(Vector2.ZERO, size))
	_draw_tail(TAIL - 5.0, 9.0, Palette.CARD_FACE)
	var fonts: Array[Font] = _fonts()
	var middle: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
	var y: float = PAD + float(_text_size(TITLE_SIZE)) - 4.0
	var title_size: int = _text_size(TITLE_SIZE)
	draw_string(
		fonts[0], Vector2(0.0, y), notice.title, middle, size.x, title_size, Palette.CARD_INK
	)
	y += GAP + 4.0
	if not notice.cards.is_empty():
		_draw_cards(fonts[1], y)
		y += _card_size().y + GAP * 1.6
	var small: int = _text_size(TEXT_SIZE)
	var ink: Color = CROSS.darkened(0.15)
	var corner: Vector2 = Vector2(PAD, y + fonts[1].get_ascent(small) - 2.0)
	draw_multiline_string(
		fonts[1], corner, notice.words, middle, size.x - PAD * 2.0, small, -1, ink
	)


## A long thin beak from the nearest side of the paper to the ant.
func _draw_tail(half: float, short: float, color: Color) -> void:
	var from: Vector2 = _tip.clamp(Vector2.ONE * 34.0, size - Vector2.ONE * 34.0)
	var way: Vector2 = _tip - from
	if way.length() < 50.0 + short:
		return
	var side: Vector2 = way.normalized().orthogonal() * half
	var tip: Vector2 = _tip - way.normalized() * short
	draw_colored_polygon(PackedVector2Array([from - side, from + side, tip]), color)


func _draw_cards(font: Font, top: float) -> void:
	var card: Vector2 = _card_size()
	var row: float = float(notice.cards.size()) * (card.x + GAP) - GAP
	for index: int in notice.cards.size():
		var corner: Vector2 = Vector2((size.x - row) * 0.5 + float(index) * (card.x + GAP), top)
		draw_set_transform(corner)
		CardPainter.card(self, font, card, notice.cards[index], false, 0.0)
		seal(self, Vector2(card.x - 9.0, 9.0), notice.seals[index] as AntNotice.Seal, MARK)
	draw_set_transform(Vector2.ZERO)


## A round seal: true, not true, or what the words are about.
static func seal(canvas: CanvasItem, center: Vector2, kind: AntNotice.Seal, radius: float) -> void:
	if kind == AntNotice.Seal.NONE:
		return
	var colors: Array[Color] = [CROSS, TICK, CROSS, Palette.WAITING]
	canvas.draw_circle(center, radius + 3.0, Palette.CARD_FACE, true, -1.0, true)
	canvas.draw_circle(center, radius, colors[kind], true, -1.0, true)
	var r: float = radius * 0.45
	var thick: float = radius * 0.3
	match kind:
		AntNotice.Seal.TRUE:
			var points: PackedVector2Array = [
				center + Vector2(-r, 0.0),
				center + Vector2(-r * 0.2, r * 0.8),
				center + Vector2(r, -r)
			]
			canvas.draw_polyline(points, Color.WHITE, thick, true)
		AntNotice.Seal.FALSE:
			var across: Vector2 = Vector2(r, -r)
			var down: Vector2 = Vector2(r, r)
			canvas.draw_line(center - down, center + down, Color.WHITE, thick, true)
			canvas.draw_line(center + across, center - across, Color.WHITE, thick, true)
		AntNotice.Seal.ASK:
			var ink: Color = Palette.CARD_INK
			canvas.draw_line(
				center - Vector2(0.0, radius * 0.6),
				center + Vector2(0.0, radius * 0.12),
				ink,
				thick * 1.2,
				true
			)
			canvas.draw_circle(
				center + Vector2(0.0, radius * 0.5), thick * 0.7, ink, true, -1.0, true
			)
