extends RefCounted
## The picture on the app icon: the head of the queen, from the same sculpture as the faces of
## the story (tools/portrait.gdshader), before the lit wall of the nest. tools/build_icon.gd turns
## it into files. Everything lies inside the middle 60 percent of the layer: launchers cut the
## rest away.

const PORTRAIT: String = "res://tools/portrait.gdshader"
## Distance of the camera, so that the head fills the part that is never cut.
const LENS: float = 7.8

const BACKGROUND: String = """
shader_type canvas_item;
void fragment() {
	vec2 p = (UV - 0.5) / 0.30;
	float depth = smoothstep(0.05, 1.45, length(p - vec2(-0.2, -0.25)));
	vec3 color = mix(vec3(0.90, 0.60, 0.24), vec3(0.15, 0.07, 0.03), depth);
	COLOR = vec4(color, 1.0);
}
"""


func background(size: int) -> Node:
	return _sheet(size, BACKGROUND)


func foreground(size: int) -> Node:
	var rect: ColorRect = ColorRect.new()
	rect.size = Vector2(size, size)
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = load(PORTRAIT)
	var numbers: Dictionary[String, Variant] = {
		"who": 1,
		"mood": 0.55,
		"turn": Vector2(0.0, 0.10),
		"lens": LENS,
		"shift": Vector2(0.0, -0.14),
		"ground": 0.0,
		"pixels": float(size),
		"head_only": true,
	}
	for key: String in numbers:
		paint.set_shader_parameter(key, numbers[key])
	rect.material = paint
	return rect


static func _sheet(size: int, code: String) -> Node:
	var shader: Shader = Shader.new()
	shader.code = code
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = shader
	var rect: ColorRect = ColorRect.new()
	rect.material = paint
	rect.size = Vector2(size, size)
	return rect
