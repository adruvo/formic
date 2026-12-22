class_name MomentRibbon
extends PanelContainer
## A band of wax over the lower part of the map that says what the colony has just achieved,
## for two seconds. The next one replaces it.

const SECONDS: float = 1.9
const RISE: float = 34.0

var _label: Label
var _motion: Tween


func _init() -> void:
	name = "Moment"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = Materials.box(Materials.WAX, Materials.WAX.lightened(0.35), 26, 8.0)
	style.content_margin_left = 40.0
	style.content_margin_right = 40.0
	add_theme_stylebox_override(&"panel", style)
	Materials.dress(self, Materials.Kind.WAX)
	_label = Label.new()
	_label.theme_type_variation = &"SubHeaderLabel"
	_label.add_theme_color_override(&"font_color", Palette.CARD_INK)
	_label.add_theme_constant_override(&"outline_size", 0)
	add_child(_label)
	visible = false


## area: the map on the screen, in the coordinates of the parent.
func say(key: StringName, area: Rect2) -> void:
	_label.text = key
	reset_size()
	var rest: Vector2 = area.position + (area.size - size) * Vector2(0.5, 0.80)
	pivot_offset = size * 0.5
	position = rest
	visible = true
	if _motion != null:
		_motion.kill()
	_motion = create_tween()
	modulate.a = 0.0
	scale = Vector2.ONE
	if Juice.reduced_motion:
		_motion.tween_property(self, "modulate:a", 1.0, 0.2)
	else:
		scale = Vector2(0.7, 0.7)
		position = rest + Vector2(0.0, RISE)
		_motion.set_parallel()
		_motion.tween_property(self, "modulate:a", 1.0, 0.12)
		_motion.tween_property(self, "position", rest, 0.3).set_trans(Tween.TRANS_BACK).set_ease(
			Tween.EASE_OUT
		)
		(
			_motion
			. tween_property(self, "scale", Vector2.ONE, 0.3)
			. set_trans(Tween.TRANS_BACK)
			. set_ease(Tween.EASE_OUT)
		)
		_motion.set_parallel(false)
	_motion.tween_interval(SECONDS)
	_motion.tween_property(self, "modulate:a", 0.0, 0.3)
	_motion.tween_callback(set_visible.bind(false))


func clear() -> void:
	if _motion != null:
		_motion.kill()
	visible = false
