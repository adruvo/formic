class_name ThoughtBubble
extends Control
## The card that the inspected ant follows right now, in a bubble above it: the number of
## the rule and the sign of its action. So the world and the board say the same thing.

const BOX: Vector2 = Vector2(104.0, 58.0)
const LIFT: float = 26.0

var _rule: int = -1
var _action: int = Cards.NONE
var _changed: float = 1.0


func _init() -> void:
	name = "Thought"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## at: the ant in the coordinates of the window. reach: how tall it is drawn there.
func show_rule(rule: int, action: int, at: Vector2, reach: float, room: Vector2) -> void:
	visible = true
	if rule != _rule or action != _action:
		_rule = rule
		_action = action
		_changed = 0.0
		queue_redraw()
	var lift: float = reach + LIFT
	var below: bool = at.y - lift - BOX.y < 0.0
	var top: float = at.y + lift if below else at.y - lift - BOX.y
	position = Vector2(clampf(at.x - BOX.x * 0.5, 4.0, maxf(room.x - BOX.x - 4.0, 4.0)), top)


func _process(delta: float) -> void:
	if not visible or _changed >= 1.0:
		return
	_changed = minf(_changed + delta * 5.0, 1.0)
	var size_now: float = 1.0 if Juice.reduced_motion else 1.0 + 0.18 * sin(_changed * PI)
	pivot_offset = BOX * 0.5
	scale = Vector2(size_now, size_now)


func _draw() -> void:
	var paper: StyleBoxFlat = StyleBoxFlat.new()
	paper.bg_color = Palette.CARD_FACE
	paper.set_corner_radius_all(16)
	paper.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	paper.shadow_size = 8
	draw_style_box(paper, Rect2(Vector2.ZERO, BOX))
	var tail: PackedVector2Array = [
		Vector2(BOX.x * 0.5 - 9.0, BOX.y - 1.0),
		Vector2(BOX.x * 0.5 + 9.0, BOX.y - 1.0),
		Vector2(BOX.x * 0.5, BOX.y + 13.0),
	]
	draw_colored_polygon(tail, Palette.CARD_FACE)
	var font: Font = get_theme_font(&"font", &"HeaderLabel")
	var text: String = str(_rule + 1) if _rule >= 0 else "-"
	draw_circle(Vector2(29.0, 29.0), 20.0, Palette.CARD_INK, true, -1.0, true)
	draw_string(
		font, Vector2(9.0, 39.0), text, HORIZONTAL_ALIGNMENT_CENTER, 40.0, 28, Palette.CARD_FACE
	)
	if _action > Cards.NONE:
		CardArt.draw(self, _action, Vector2(74.0, 29.0), 38.0, Palette.CARD_INK)
	else:
		draw_string(
			font, Vector2(56.0, 39.0), "?", HORIZONTAL_ALIGNMENT_CENTER, 36.0, 30, Palette.CARD_INK
		)
