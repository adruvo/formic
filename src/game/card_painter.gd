class_name CardPainter
extends RefCounted
## Draws a card and an empty slot: a thick tile of pale wood with a colored band per kind, a
## big picture and its name. Shared by the board, the shelf, flying cards and dialogs.

const TILE: Vector2 = Vector2(122.0, 94.0)
const PHONE_TILE: Vector2 = Vector2(170.0, 108.0)
## Width of the trail column: a drop with its letter needs no name.
const MARKER_SHARE: float = 0.66
const LABEL_SIZE: float = 26.0
## On a phone the name fills the wider tile.
const PHONE_LABEL_SIZE: float = 34.0
const MIN_LABEL_SIZE: int = 20
const BAND: float = 10.0
## Thickness of the tile, seen at its lower edge.
const EDGE: float = 7.0

static var _boxes: Dictionary[String, StyleBoxFlat] = {}


static func tile_size() -> Vector2:
	return PHONE_TILE if PhonePage.active() else TILE


## lift 0..1: how far the card is above the board.
static func card(
	canvas: CanvasItem, font: Font, size: Vector2, kind_of_card: int, locked: bool, lift: float
) -> void:
	var tint: Color = CardArt.kind_color(kind_of_card)
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	var shadow: StyleBoxFlat = _box("shadow", Color(0.0, 0.0, 0.0, 0.42 - 0.14 * lift), 14)
	shadow.shadow_color = Color(0.0, 0.0, 0.0, 0.3)
	shadow.shadow_size = roundi(3.0 + 14.0 * lift)
	if not locked:
		canvas.draw_style_box(shadow, Rect2(Vector2(2.0, 5.0) + Vector2(8.0, 20.0) * lift, size))
	var face: Color = Palette.CARD_FACE.darkened(0.3 if locked else 0.0)
	var side: StyleBoxFlat = _box("side", tint.darkened(0.58 if locked else 0.42), 13)
	canvas.draw_style_box(side, rect)
	var top: StyleBoxFlat = _box("band", tint.darkened(0.3 if locked else 0.04), 13)
	canvas.draw_style_box(top, Rect2(Vector2.ZERO, size - Vector2(0.0, EDGE)))
	var paper: StyleBoxFlat = _box("paper", face, 10)
	var inner: Rect2 = Rect2(Vector2(3.0, BAND), size - Vector2(6.0, BAND + EDGE + 3.0))
	canvas.draw_style_box(paper, inner)
	# A little grain and a lit upper edge, so the tile is a thing and not a rectangle.
	for line: int in 3:
		var y: float = inner.position.y + inner.size.y * (0.24 + 0.27 * float(line))
		canvas.draw_line(
			Vector2(inner.position.x + 6.0, y),
			Vector2(inner.end.x - 6.0, y + float(line % 2) * 2.0 - 1.0),
			Color(face.darkened(0.16), 0.35),
			1.5,
			true
		)
	canvas.draw_line(
		Vector2(11.0, 2.5), Vector2(size.x - 11.0, 2.5), tint.lightened(0.5), 2.0, true
	)
	var narrow: bool = size.x < size.y
	var middle: Vector2 = Vector2(size.x * 0.5, size.y * (0.5 if narrow else 0.385))
	var ink: Color = Palette.CARD_INK
	var drop: bool = Cards.kind(kind_of_card) == Cards.Kind.MARKER and not narrow
	CardArt.draw(canvas, kind_of_card, middle, size.y * (0.44 if drop else 0.62), ink)
	if narrow:
		var letter: String = "ABC"[clampi(Cards.channel(kind_of_card), 0, 2)]
		var letter_size: int = roundi(size.y * 0.3)
		text(canvas, font, letter, middle.y + size.y * 0.185, size.x, letter_size, Color.WHITE)
	else:
		var name_text: String = canvas.tr(Cards.name_key(kind_of_card))
		var full: float = PHONE_LABEL_SIZE if PhonePage.active() else LABEL_SIZE
		var label_size: int = roundi(full * size.y / tile_size().y)
		text(canvas, font, name_text, size.y - EDGE - 11.0, size.x, label_size, ink)


## A carved recess. glow: a held card fits here. faint: nothing can be put here.
static func slot(
	canvas: CanvasItem, size: Vector2, color: Color, glow: float, faint: bool, plus: bool
) -> void:
	var rect: Rect2 = Rect2(Vector2(2.0, 2.0), size - Vector2(4.0, 4.0))
	var hole: StyleBoxFlat = _box("hole", Color(0.0, 0.0, 0.0, 0.16 if faint else 0.42), 13)
	canvas.draw_style_box(hole, rect)
	if faint:
		return
	var rim: StyleBoxFlat = _box("rim", Color.TRANSPARENT, 13)
	rim.draw_center = false
	rim.border_color = Color(0.0, 0.0, 0.0, 0.55)
	rim.border_width_top = 4
	rim.border_width_left = 2
	canvas.draw_style_box(rim, rect)
	var line: StyleBoxFlat = _box("line", Color(color, 0.16 * glow), 13)
	line.border_color = Color(color, 0.34 + 0.66 * glow)
	line.set_border_width_all(2 if glow < 0.5 else 4)
	canvas.draw_style_box(line, rect)
	if plus:
		var center: Vector2 = size * 0.5
		var mark: Color = Color(color, 0.38 + 0.5 * glow)
		canvas.draw_line(center - Vector2(9.0, 0.0), center + Vector2(9.0, 0.0), mark, 3.5, true)
		canvas.draw_line(center - Vector2(0.0, 9.0), center + Vector2(0.0, 9.0), mark, 3.5, true)


## A centered line that shrinks until it fits.
static func text(
	canvas: CanvasItem,
	font: Font,
	words: String,
	baseline: float,
	room: float,
	wanted: int,
	color: Color
) -> void:
	var font_size: int = wanted
	var left: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
	var width: float = font.get_string_size(words, left, -1.0, font_size).x
	while width > room - 10.0 and font_size > MIN_LABEL_SIZE:
		font_size -= 1
		width = font.get_string_size(words, left, -1.0, font_size).x
	canvas.draw_string(
		font, Vector2((room - width) * 0.5, baseline), words, left, -1.0, font_size, color
	)


static func _box(key: String, color: Color, radius: int) -> StyleBoxFlat:
	var box: StyleBoxFlat = _boxes.get(key)
	if box == null:
		box = StyleBoxFlat.new()
		box.set_corner_radius_all(radius)
		box.anti_aliasing_size = 1.2
		_boxes[key] = box
	box.bg_color = color
	return box
