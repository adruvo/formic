class_name Parts
extends RefCounted
## Small pieces that several screens are built from.


## Darkens what lies behind a screen.
static func dim(screen: Control, amount: float) -> ColorRect:
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(Palette.BACKGROUND_DEEP, amount)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(shade)
	return shade


static func label(parent: Control, variation: StringName, text: String) -> Label:
	var made: Label = Label.new()
	made.theme_type_variation = variation
	made.text = text
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(made)
	return made


static func button(parent: Control, text: String, primary: bool, width: float = 0.0) -> Button:
	var made: Button = Button.new()
	made.text = text
	made.custom_minimum_size = Vector2(width, 80.0)
	PhonePage.touch(made)
	if primary:
		made.theme_type_variation = &"PrimaryButton"
	parent.add_child(made)
	return made


## Things that come onto a page one after another, each with a small drop of its own size.
static func cascade(things: Array[Control], step: float = 0.04) -> void:
	if Juice.reduced_motion:
		return
	for at: int in things.size():
		var thing: Control = things[at]
		thing.modulate.a = 0.0
		thing.pivot_offset = thing.size * 0.5
		thing.scale = Vector2(0.88, 0.88)
		var tween: Tween = thing.create_tween().set_parallel()
		tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		var wait: float = float(at) * step
		tween.tween_property(thing, "modulate:a", 1.0, 0.12).set_delay(wait)
		(
			tween
			. tween_property(thing, "scale", Vector2.ONE, 0.28)
			. set_delay(wait)
			. set_trans(Tween.TRANS_BACK)
			. set_ease(Tween.EASE_OUT)
		)


## A leaf, the sign of a win that cost next to no ants.
static func draw_leaf(canvas: CanvasItem, center: Vector2, size: float, earned: bool) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for side: int in 2:
		for step: int in 9:
			var t: float = float(step) / 8.0
			var along: float = t if side == 0 else 1.0 - t
			var wide: float = sin(PI * pow(along, 0.85)) * (0.36 if side == 0 else -0.36)
			points.append(center + Vector2((along - 0.5) * 1.1, wide).rotated(-0.7) * size)
	var fill: Color = Palette.ACCENT if earned else Color(Palette.BACKGROUND_DEEP, 0.8)
	canvas.draw_colored_polygon(points, fill)
	points.append(points[0])
	canvas.draw_polyline(points, Palette.OUTLINE_BRIGHT, 2.0, true)
	var from: Vector2 = center + Vector2(-0.72, 0.0).rotated(-0.7) * size
	var to: Vector2 = center + Vector2(0.4, 0.0).rotated(-0.7) * size
	var vein: Color = Palette.ACCENT.darkened(0.45) if earned else Palette.OUTLINE_BRIGHT
	canvas.draw_line(from, to, vein, 3.0, true)
