class_name FitBox
extends Container
## Fills its parent and draws its child smaller when it would not fit: a bigger interface
## size, a long language or a small window never push anything off the screen.

const SMALLEST: float = 0.5


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN or size.x <= 0.0 or size.y <= 0.0:
		return
	for child: Node in get_children():
		if child is Control:
			var control: Control = child
			var need: Vector2 = control.get_combined_minimum_size()
			var zoom: float = 1.0
			if need.x > 0.0 and need.y > 0.0:
				zoom = clampf(minf(size.x / need.x, size.y / need.y), SMALLEST, 1.0)
			fit_child_in_rect(control, Rect2(Vector2.ZERO, size / zoom))
			control.scale = Vector2(zoom, zoom)
