class_name LeafMark
extends Control
## The leaf badge as a control: earned or only its outline.

var earned: bool = false:
	set(value):
		earned = value
		queue_redraw()


func _init(size_value: float = 44.0) -> void:
	custom_minimum_size = Vector2(size_value, size_value)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	Parts.draw_leaf(self, size * 0.5, minf(size.x, size.y) * 0.8, earned)
