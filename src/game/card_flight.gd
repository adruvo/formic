class_name CardFlight
extends Control
## A card in the air. Under the pointer it swings with the hand (hang()); sent off by itself it
## flies in an arc to a slot, back to the shelf, or drops off the board (fly()).

const FLY_SECONDS: float = 0.17
const SWING: float = 0.00042
const MAX_TILT: float = 0.34

var card: int = Cards.NONE

var _hangs: bool = false
var _tilt: float = 0.0
var _last: Vector2 = Vector2.INF
var _lift: float = 0.0


## The preview of a dragged card.
static func hang(shown_card: int, tile: Vector2) -> Control:
	var holder: Control = Control.new()
	var flight: CardFlight = CardFlight.new()
	flight.card = shown_card
	flight.size = tile
	flight.position = -tile * 0.5
	flight._hangs = true
	holder.add_child(flight)
	return holder


## Sends a card from one rectangle of the screen to another, then calls done.
static func fly(
	layer: Control, shown_card: int, from: Rect2, to: Rect2, done: Callable, delay: float = 0.0
) -> void:
	if Juice.reduced_motion or layer == null or not layer.is_inside_tree():
		if done.is_valid():
			done.call()
		return
	var flight: CardFlight = CardFlight.new()
	flight.card = shown_card
	layer.add_child(flight)
	flight._start(from, to, done, delay)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS


func _start(from: Rect2, to: Rect2, done: Callable, delay: float) -> void:
	size = from.size
	var here: Transform2D = (get_parent() as Control).get_global_transform().affine_inverse()
	var start: Vector2 = here * from.get_center()
	var finish: Vector2 = here * to.get_center()
	visible = delay <= 0.0
	pivot_offset = size * 0.5
	_place(0.0, start, finish)
	var tween: Tween = create_tween()
	if delay > 0.0:
		tween.tween_interval(delay)
		tween.tween_callback(show)
	var seconds: float = FLY_SECONDS + start.distance_to(finish) * 0.00006
	tween.tween_method(_place.bind(start, finish), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(_land.bind(done))


func _place(t: float, start: Vector2, finish: Vector2) -> void:
	var arc: float = sin(t * PI)
	position = start.lerp(finish, t) - size * 0.5 - Vector2(0.0, 44.0 * arc)
	rotation = clampf((finish.x - start.x) * 0.0006, -0.3, 0.3) * arc
	scale = Vector2.ONE * (1.0 + 0.16 * arc)
	_lift = arc
	queue_redraw()


func _land(done: Callable) -> void:
	if done.is_valid():
		done.call()
	queue_free()


func _ready() -> void:
	if _hangs:
		pivot_offset = size * 0.5
		if Juice.reduced_motion:
			_lift = 0.6
			return
		var tween: Tween = create_tween().set_parallel()
		tween.tween_property(self, "scale", Vector2.ONE * 1.14, 0.14).set_trans(Tween.TRANS_BACK)
		tween.tween_property(self, "_lift", 1.0, 0.14)


func _process(delta: float) -> void:
	if not _hangs or Juice.reduced_motion:
		return
	var now: Vector2 = global_position
	if _last == Vector2.INF:
		_last = now
	var speed: float = (now.x - _last.x) / maxf(delta, 0.001)
	_last = now
	_tilt = lerpf(_tilt, clampf(speed * SWING, -MAX_TILT, MAX_TILT), 1.0 - exp(-delta * 14.0))
	rotation = _tilt + 0.03
	queue_redraw()


func _draw() -> void:
	CardPainter.card(self, get_theme_font(&"font", &"KeycapLabel"), size, card, false, _lift)
