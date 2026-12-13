shader_type canvas_item;
render_mode blend_add;
// The three scent channels as droplets that glow on the ground. A strong trail is a wide
// wet band, a fading one breaks up into single drops.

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

// Little discs scattered over the ground, each twinkles at its own time.
float drops(vec2 p, float t) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float best = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			float h = hash(i + o);
			vec2 c = o + vec2(h, hash(i + o + 19.7)) - f;
			float size = 0.16 + 0.26 * hash(i + o + 5.1);
			float twinkle = 0.65 + 0.35 * sin(t * (1.2 + h * 2.0) + h * 40.0);
			best = max(best, smoothstep(size, size * 0.35, length(c)) * twinkle);
		}
	}
	return best;
}

void fragment() {
	vec2 px = 0.6 / grid;
	vec3 v = texture(scents, UV).rgb * 0.36;
	v += texture(scents, UV + vec2(px.x, 0.0)).rgb * 0.16;
	v += texture(scents, UV - vec2(px.x, 0.0)).rgb * 0.16;
	v += texture(scents, UV + vec2(0.0, px.y)).rgb * 0.16;
	v += texture(scents, UV - vec2(0.0, px.y)).rgb * 0.16;
	v *= strength;
	vec3 glow = 1.0 - exp(-v * 0.42);
	float t = TIME * (1.0 - still);
	vec2 cell = UV * grid;
	float shimmer = noise(cell * 1.3 + vec2(t * 0.9, -t * 0.6));
	float dots = drops(cell * 1.15, t);
	vec3 band = glow * glow * (0.34 + 0.22 * shimmer);
	vec3 wet = sqrt(glow) * dots * 0.55;
	vec3 sum = band + wet;
	vec3 color = color_a * sum.r + color_b * sum.g + color_c * sum.b;
	COLOR = vec4(color, 1.0);
}
