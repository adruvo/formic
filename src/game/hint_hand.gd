class_name HintHand
extends Control
## The ghost hand of the tutorial: glides from a card in the tray to the slot it belongs
## in, again and again, until the player has done it.

const LOOP_SECONDS: float = 1.9

var from_control: Control
var to_control: Control
var card: int = Cards.NONE

var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Keeps pointing while the result of a lost run explains what to change.
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func point(from: Control, to: Control, shown_card: int) -> void:
	if from != from_control or to != to_control:
		_time = 0.0
	from_control = from
	to_control = to
	card = shown_card
	visible = from != null and to != null


func _process(delta: float) -> void:
	if visible:
		_time += delta
		queue_redraw()


func _draw() -> void:
	if not is_instance_valid(from_control) or not is_instance_valid(to_control):
		return
	var origin: Vector2 = get_global_transform().affine_inverse() * Vector2.ZERO
	var start: Vector2 = from_control.get_global_rect().get_center() + origin
	var finish: Vector2 = to_control.get_global_rect().get_center() + origin
	var progress: float = fmod(_time, LOOP_SECONDS) / LOOP_SECONDS
	if Juice.reduced_motion:
		progress = 0.75
	var travel: float = smoothstep(0.15, 0.75, progress)
	var lift: float = sin(travel * PI) * -46.0
	var at: Vector2 = start.lerp(finish, travel) + Vector2(0.0, lift)
	var fade: float = minf(smoothstep(0.0, 0.12, progress), 1.0 - smoothstep(0.88, 1.0, progress))
	var pulse: float = 0.5 + 0.5 * sin(_time * 5.0)
	draw_arc(finish, 50.0 + pulse * 6.0, 0.0, TAU, 40, Color(Palette.ACCENT, 0.85), 4.0, true)
	for dot: int in 9:
		var t: float = float(dot) / 8.0
		var spot: Vector2 = start.lerp(finish, t) + Vector2(0.0, sin(t * PI) * -46.0)
		draw_circle(spot, 3.5, Color(Palette.ACCENT, 0.5), true, -1.0, true)
	if card != Cards.NONE:
		var box: Rect2 = Rect2(at - Vector2(30.0, 26.0), Vector2(60.0, 52.0))
		draw_rect(box, Color(Palette.CARD_FACE, 0.85 * fade))
		CardArt.draw(self, card, at, 30.0, Color(Palette.CARD_INK, fade))
	_draw_hand(at + Vector2(14.0, 20.0), fade)


func _draw_hand(tip: Vector2, fade: float) -> void:
	var shape: PackedVector2Array = PackedVector2Array()
	for point_value: Vector2 in [
		Vector2(0.0, 0.0),
		Vector2(9.0, 4.0),
		Vector2(11.0, 26.0),
		Vector2(30.0, 30.0),
		Vector2(34.0, 58.0),
		Vector2(4.0, 62.0),
		Vector2(-12.0, 40.0),
		Vector2(-6.0, 32.0)
	]:
		shape.append(tip + point_value)
	draw_colored_polygon(shape, Color(1.0, 1.0, 1.0, 0.95 * fade))
	shape.append(shape[0])
	draw_polyline(shape, Color(Palette.CARD_INK, fade), 3.0, true)
