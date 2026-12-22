class_name Materials
extends RefCounted
## What the panels of the game are made of. Every part of the screen has its material: the
## board and the signs are wood, words of advice lie on a leaf, the shelf is cut soil and
## things of value are wax. The style box gives shape and color, the shader the surface.

enum Kind { WOOD, LEAF, SOIL, WAX }

const SHADER: Shader = preload("res://assets/shaders/material.gdshader")
const WOOD: Color = Color("6e4a2e")
const PLANK: Color = Color("8b6140")
const SIGN: Color = Color("5f3f27")
## Signs over the map: dark enough that pale letters stand out on sand and snow alike.
const PLATE: Color = Color("2c1b10")
const LEAF: Color = Color("3f6127")
const LEAF_EDGE: Color = Color("8fbf4a")
const SOIL: Color = Color("5a3a24")
const WAX: Color = Color("c98a2b")


## Gives a panel its surface and keeps the pattern right when the panel changes its size.
static func dress(panel: Control, kind: Kind) -> void:
	var surface: ShaderMaterial = ShaderMaterial.new()
	surface.shader = SHADER
	surface.set_shader_parameter("kind", kind)
	surface.set_shader_parameter("seed", float(panel.name.hash() % 97))
	panel.material = surface
	var follow: Callable = func() -> void:
		surface.set_shader_parameter("area", panel.size.max(Vector2.ONE))
	panel.resized.connect(follow)
	follow.call()


static func box(color: Color, edge: Color, radius: int, padding: float) -> StyleBoxFlat:
	var made: StyleBoxFlat = StyleBoxFlat.new()
	made.bg_color = color
	made.border_color = edge
	made.set_border_width_all(2)
	made.border_width_bottom = 5
	made.set_corner_radius_all(radius)
	made.set_content_margin_all(padding)
	made.shadow_color = Color(0.0, 0.0, 0.0, 0.38)
	made.shadow_size = 9
	made.shadow_offset = Vector2(0.0, 4.0)
	return made


## A small wooden sign that hangs over the map.
static func make_sign(node_name: String) -> PanelContainer:
	var made: PanelContainer = PanelContainer.new()
	made.name = node_name
	var style: StyleBoxFlat = box(PLATE, Palette.OUTLINE, 14, 6.0)
	style.border_width_bottom = 3
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	made.add_theme_stylebox_override(&"panel", style)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dress(made, Kind.WOOD)
	return made
