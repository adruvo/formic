class_name HudIcon
extends Control
## The small pictures on the signs over the map: a crumb, a clock, an ant. Known from the map
## and the board, shorter than words and the same in every language.

enum Kind { FOOD, TIME, ANTS }

const SIDE: float = 34.0

var _kind: Kind


func _init(kind: Kind) -> void:
	_kind = kind
	custom_minimum_size = Vector2(SIDE, SIDE)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var middle: Vector2 = size * 0.5
	match _kind:
		Kind.FOOD:
			for crumb: Vector3 in [
				Vector3(-7.0, 5.0, 8.0), Vector3(8.0, 6.0, 7.0), Vector3(0.0, -5.0, 9.0)
			]:
				var at: Vector2 = middle + Vector2(crumb.x, crumb.y)
				draw_circle(at, crumb.z, Palette.FOOD.darkened(0.45), true, -1.0, true)
				draw_circle(at, crumb.z - 1.6, Palette.FOOD, true, -1.0, true)
				var shine: Vector2 = at - Vector2(crumb.z, crumb.z) * 0.3
				draw_circle(shine, crumb.z * 0.26, Palette.CARD_FACE, true, -1.0, true)
		Kind.TIME:
			draw_circle(middle, 15.0, Palette.TEXT, true, -1.0, true)
			draw_circle(middle, 11.5, Palette.CARD_INK, true, -1.0, true)
			var hand: Color = Palette.TEXT
			draw_line(middle, middle + Vector2(0.0, -8.5), hand, 3.0, true)
			draw_line(middle, middle + Vector2(6.0, 3.5), hand, 3.0, true)
		Kind.ANTS:
			CardArt.ant(self, middle, 20.0, Palette.ANT)
