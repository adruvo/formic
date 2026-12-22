extends RefCounted
## The picture on the app icon: the face of a worker ant that has found a crumb. tools/build_icon.gd
## turns it into files. Everything lies inside the middle 60 percent of the layer: launchers
## cut the rest away. Few, big shapes, so it is still a face at 16 pixels.

const BACKGROUND: String = """
shader_type canvas_item;
void fragment() {
	vec2 p = (UV - 0.5) / 0.30;
	float depth = smoothstep(0.1, 1.75, length(p - vec2(0.0, -0.1)));
	vec3 color = mix(vec3(0.55, 0.34, 0.16), vec3(0.13, 0.075, 0.04), depth);
	// The round mouth of the nest behind the head.
	float ring = abs(length(p - vec2(0.0, 0.05)) - 1.22 - 0.03 * sin(atan(p.y, p.x) * 11.0));
	color = mix(color, color * 0.55, 1.0 - smoothstep(0.02, 0.07, ring));
	COLOR = vec4(color, 1.0);
}
"""

const FACE: String = """
shader_type canvas_item;

float segment(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

float egg(vec2 p, vec2 c, vec2 r) {
	vec2 q = (p - c) / r;
	return (length(q) - 1.0) * min(r.x, r.y);
}

void lay(vec3 tint, float d, inout vec3 color, inout float alpha) {
	float mask = 1.0 - smoothstep(-0.006, 0.006, d);
	color = mix(color, tint, mask);
	alpha = max(alpha, mask);
}

vec3 round_tint(vec3 tint, vec2 q) {
	vec3 n = vec3(q, sqrt(max(1.0 - dot(q, q), 0.0)));
	float lit = max(dot(n, normalize(vec3(-0.45, -0.65, 0.65))), 0.0);
	return tint * (0.50 + 0.66 * lit) + vec3(1.0, 0.95, 0.8) * pow(lit, 26.0) * 0.45;
}

void fragment() {
	vec2 p = (UV - 0.5) / 0.30 + vec2(0.0, 0.03);
	vec2 m = vec2(abs(p.x), p.y);
	float side = p.x < 0.0 ? -1.0 : 1.0;
	vec3 rim = vec3(0.11, 0.05, 0.02);
	vec3 amber = vec3(1.0, 0.67, 0.25);
	vec3 color = rim;
	float alpha = 0.0;
	vec2 knee = vec2(0.50, -0.88);
	vec2 tip = vec2(0.90, -0.70);
	float feeler = min(segment(m, vec2(0.22, -0.40), knee), segment(m, knee, tip));
	float knob = length(m - tip);
	float width = 0.66 - 0.17 * smoothstep(-0.1, 0.65, p.y);
	vec2 face_q = vec2(p.x / width, (p.y + 0.02) / 0.60);
	float face = (pow(pow(abs(face_q.x), 2.3) + pow(abs(face_q.y), 2.3), 1.0 / 2.3) - 1.0) * 0.55;
	vec2 bend = vec2(0.40, 0.72);
	float jaw = segment(m, vec2(0.36, 0.42), bend) - 0.02;
	jaw = min(jaw, segment(m, bend, vec2(0.17, 0.93)) + 0.015);
	vec2 crumb_q = (p - vec2(0.0, 0.70)) / 0.235;
	float crumb = (length(crumb_q) - 1.0) * 0.235;
	// One dark line around everything, so the face stands on any ground.
	float all = min(min(min(feeler - 0.075, knob - 0.125), face), min(jaw - 0.095, crumb));
	lay(rim, all - 0.065, color, alpha);
	lay(vec3(0.80, 0.44, 0.13), feeler - 0.075, color, alpha);
	vec2 knob_q = (m - tip) / 0.125 * vec2(side, 1.0);
	lay(round_tint(vec3(0.78, 0.95, 0.32), knob_q), knob - 0.125, color, alpha);
	lay(rim, face - 0.045, color, alpha);
	lay(round_tint(amber, face_q * 0.93), face, color, alpha);
	lay(rim, jaw - 0.14, color, alpha);
	float dusk = 1.0 - 0.35 * smoothstep(0.5, 0.95, p.y);
	lay(vec3(0.62, 0.24, 0.09) * dusk, jaw - 0.090, color, alpha);
	lay(rim, crumb - 0.05, color, alpha);
	lay(round_tint(vec3(0.72, 0.95, 0.25), crumb_q), crumb, color, alpha);
	// Big dark eyes under slanted lids: alert, a little stubborn.
	float eye = egg(m, vec2(0.325, 0.0), vec2(0.215, 0.275));
	float lid = dot(m - vec2(0.325, -0.165), normalize(vec2(0.36, 1.0)));
	float open = max(eye, -lid);
	lay(vec3(0.70, 0.40, 0.12), eye - 0.035, color, alpha);
	lay(vec3(0.07, 0.03, 0.02), open, color, alpha);
	lay(vec3(1.0, 0.98, 0.92), length(p - vec2(0.325 * side - 0.065, -0.045)) - 0.072, color, alpha);
	lay(vec3(0.72, 0.95, 0.25), length(p - vec2(0.325 * side + 0.06, 0.13)) - 0.04, color, alpha);
	float brow = max(abs(lid) - 0.034, egg(m, vec2(0.325, 0.0), vec2(0.27, 0.33)));
	lay(vec3(0.52, 0.26, 0.07), brow, color, alpha);
	COLOR = vec4(color, alpha);
}
"""


func background(size: int) -> Node:
	return _sheet(size, BACKGROUND)


func foreground(size: int) -> Node:
	return _sheet(size, FACE)


static func _sheet(size: int, code: String) -> Node:
	var shader: Shader = Shader.new()
	shader.code = code
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = shader
	var rect: ColorRect = ColorRect.new()
	rect.material = paint
	rect.size = Vector2(size, size)
	return rect
