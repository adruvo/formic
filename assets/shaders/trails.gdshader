shader_type canvas_item;
render_mode blend_add;
// The three scent channels as glowing, slightly flowing light on the ground.

uniform sampler2D scents : filter_linear, repeat_disable;
uniform vec2 grid = vec2(96.0, 60.0);
uniform float strength = 1.0;
uniform vec3 color_a : source_color = vec3(0.2, 0.9, 0.82);
uniform vec3 color_b : source_color = vec3(1.0, 0.37, 0.63);
uniform vec3 color_c : source_color = vec3(1.0, 0.83, 0.28);
uniform float still = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 px = 0.55 / grid;
	vec3 v = texture(scents, UV).rgb * 0.36;
	v += texture(scents, UV + vec2(px.x, 0.0)).rgb * 0.16;
	v += texture(scents, UV - vec2(px.x, 0.0)).rgb * 0.16;
	v += texture(scents, UV + vec2(0.0, px.y)).rgb * 0.16;
	v += texture(scents, UV - vec2(0.0, px.y)).rgb * 0.16;
	v *= strength;
	vec3 glow = 1.0 - exp(-v * 0.55);
	float t = TIME * (1.0 - still);
	float shimmer = 0.78 + 0.3 * noise(UV * grid * 1.6 + vec2(t * 0.9, -t * 0.6));
	vec3 color = color_a * glow.r + color_b * glow.g + color_c * glow.b;
	float core = max(glow.r, max(glow.g, glow.b));
	color += vec3(1.0) * pow(core, 5.0) * 0.25;
	COLOR = vec4(color * shimmer * 0.9, 1.0);
}
