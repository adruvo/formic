shader_type canvas_item;
// The three scent trails as damp, colored streaks on the ground. Little drops travel along
// a trail towards the stronger scent, which is the way an ant that follows it takes. Busy
// trails are dense, fading ones break up into single drops.

uniform sampler2D scents : filter_linear, repeat_disable;
uniform vec2 grid = vec2(96.0, 60.0);
uniform float strength = 1.0;
uniform vec3 color_a : source_color = vec3(0.2, 0.9, 0.82);
uniform vec3 color_b : source_color = vec3(1.0, 0.37, 0.63);
uniform vec3 color_c : source_color = vec3(1.0, 0.83, 0.28);
uniform float still = 0.0;
uniform float simple = 0.0;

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

vec3 soft(vec2 uv, vec2 px) {
	vec3 v = texture(scents, uv).rgb * 0.34;
	v += texture(scents, uv + vec2(px.x, 0.0)).rgb * 0.165;
	v += texture(scents, uv - vec2(px.x, 0.0)).rgb * 0.165;
	v += texture(scents, uv + vec2(0.0, px.y)).rgb * 0.165;
	v += texture(scents, uv - vec2(0.0, px.y)).rgb * 0.165;
	return v * strength;
}

// Round drops on a grid that drifts along `dir`, each with a small highlight.
vec2 drops(vec2 cell, float amount, float t) {
	vec2 i = floor(cell);
	vec2 f = fract(cell);
	float body = 0.0;
	float shine = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			float h = hash(i + o);
			// No drop here, or none that reaches this pixel: the largest has a radius of 0.3.
			if (h * 0.9 >= amount) {
				continue;
			}
			vec2 c = o + 0.5 + (vec2(h, hash(i + o + 19.7)) - 0.5) * 0.7 - f;
			if (dot(c, c) >= 0.0901) {
				continue;
			}
			float present = smoothstep(h * 0.9, h * 0.9 + 0.12, amount);
			float size = (0.13 + 0.17 * hash(i + o + 5.1)) * (0.6 + 0.4 * present) * present;
			float d = length(c);
			body = max(body, smoothstep(size, size * 0.6, d) * present);
			shine = max(shine, smoothstep(size * 0.45, 0.0, length(c + vec2(-0.3, -0.35) * size)) * present);
		}
	}
	return vec2(body, shine);
}

void fragment() {
	vec2 px = 0.75 / grid;
	vec3 v = soft(UV, px);
	float total = v.r + v.g + v.b;
	if (total < 0.02) {
		discard;
	}
	float t = TIME * (1.0 - still);
	vec2 cell = UV * grid;
	vec3 share = v / total;
	vec3 color = color_a * share.r + color_b * share.g + color_c * share.b;
	float level = 1.0 - exp(-total * 0.42);
	float grain = noise(cell * 2.3) * 0.6 + noise(cell * 5.1) * 0.4;
	// The damp streak: darker soil with a hint of the color.
	float band = smoothstep(0.10, 0.95, level + (grain - 0.5) * 0.35);
	vec3 result = color * 0.42;
	float alpha = band * 0.40;
	// Distance from the source shows in the scent itself (it fades evenly), so stripes of
	// equal scent that move are drops that walk along the trail.
	float along = log(max(total, 0.02));
	float pulse = 0.5 + 0.5 * sin(along * 7.0 - t * 2.6);
	vec2 wet = simple > 0.5 ? vec2(band * smoothstep(0.55, 0.8, grain), 0.0) : drops(cell * 1.45, level * 1.05, t);
	float lively = 0.62 + 0.38 * pulse;
	result = mix(result, color * (0.72 + 0.30 * pulse), wet.x);
	alpha = max(alpha, wet.x * 0.82 * lively);
	result += vec3(1.0) * wet.y * 0.5 * lively;
	COLOR = vec4(result, alpha);
}
