class_name StarRow
extends Control
## Three stars (or fewer), some of them filled. Used on the result screen and the colony map.

const POINTS: int = 5

var filled: int = 0
var star_size: float = 44.0
var total: int = 3
var _shown: PackedFloat32Array = [0.0, 0.0, 0.0]


func _init(size_value: float = 44.0, star_count: int = 3) -> void:
	star_size = size_value
	total = star_count
	custom_minimum_size = Vector2(size_value * (1.1 * float(total) + 0.1), size_value * 1.1)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows the stars at once.
func set_filled(count: int) -> void:
	filled = clampi(count, 0, 3)
	for index: int in 3:
		_shown[index] = 1.0 if index < filled else 0.0
	queue_redraw()


## Pops the stars in one after another. Returns the tween so callers can wait for it.
func reveal(count: int, on_star: Callable = Callable()) -> Tween:
	filled = clampi(count, 0, 3)
	_shown = PackedFloat32Array([0.0, 0.0, 0.0])
	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_interval(0.25)
	for index: int in filled:
		if on_star.is_valid():
			tween.tween_callback(on_star.bind(index))
		var seconds: float = 0.02 if Juice.reduced_motion else 0.32
		(
			tween
			. tween_method(_set_star.bind(index), 0.0, 1.0, seconds)
			. set_trans(Tween.TRANS_BACK)
			. set_ease(Tween.EASE_OUT)
		)
		tween.tween_interval(0.12)
	return tween


func _set_star(value: float, index: int) -> void:
	_shown[index] = value
	queue_redraw()


func _draw() -> void:
	for index: int in total:
		var center: Vector2 = Vector2(star_size * (0.6 + float(index) * 1.1), size.y * 0.5)
		draw_colored_polygon(_star(center, star_size * 0.5), Color(Palette.BACKGROUND_DEEP, 0.8))
		draw_polyline(_star(center, star_size * 0.5, true), Palette.OUTLINE_BRIGHT, 2.0, true)
		var grow: float = _shown[index]
		if grow > 0.01:
			draw_colored_polygon(_star(center, star_size * 0.5 * grow), Color("ffd447"))
			draw_colored_polygon(
				_star(center - Vector2(0.0, 2.0), star_size * 0.3 * grow), Color("fff0a8")
			)


func _star(center: Vector2, radius: float, closed: bool = false) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for step: int in POINTS * 2:
		var reach: float = radius if step % 2 == 0 else radius * 0.46
		points.append(center + Vector2.UP.rotated(PI * float(step) / float(POINTS)) * reach)
	if closed:
		points.append(points[0])
	return points
