shader_type canvas_item;
// The nest mound, alive: it grows with the colony, new entrances open, the heart glows and
// breathes while food comes in. Lit like the ants, from the upper left.

uniform float growth = 0.3;
uniform float bustle = 0.0;
uniform float still = 0.0;
// Sizes of pellets that are drawn, fewer with simple effects.
uniform int layers = 3;
// Everything stands still: the board is stopped or the colony lost.
uniform float cold = 0.0;
uniform float seed = 0.0;
uniform vec3 soil_dark : source_color = vec3(0.22, 0.15, 0.09);
uniform vec3 soil_light : source_color = vec3(0.43, 0.3, 0.18);
uniform vec3 glow_color : source_color = vec3(1.0, 0.66, 0.26);

const float SPAN = 9.0;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float radius_of_mound() {
	return mix(3.5, 6.4, growth);
}

float height_at(vec2 p) {
	float r = length(p);
	float edge = radius_of_mound() * (0.93 + 0.13 * noise(p / max(r, 0.0001) * 1.7 + seed));
	float h = 1.0 - smoothstep(1.2, edge, r);
	h = h * h * (3.0 - 2.0 * h);
	// The rim of the crater is the highest place.
	h -= (1.0 - smoothstep(0.7, 2.1, r)) * 0.9;
	return h;
}

// Pellets of soil: x = relief of the closest one, y = its shade, z = coverage.
vec3 pellets(vec2 p, float density) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec3 best = vec3(0.0);
	float top = -1.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			float h = hash(i + o + seed);
			if (h > density) {
				continue;
			}
			vec2 c = o + 0.5 + (vec2(hash(i + o + 7.7), hash(i + o + 3.1)) - 0.5) * 0.8 - f;
			// The largest pellet has a radius of 0.56.
			if (h <= top || dot(c, c) >= 0.314) {
				continue;
			}
			float size = 0.34 + 0.22 * hash(i + o + 11.0);
			float d = length(c) / size;
			if (d < 1.0) {
				top = h;
				float lit = dot(c / size, vec2(0.62, 0.72));
				best = vec3(0.5 + 0.62 * lit, hash(i + o + 23.0), smoothstep(1.0, 0.82, d));
			}
		}
	}
	return best;
}

void hole(vec2 p, vec2 at, float size, float light, inout vec3 color, inout float alpha) {
	float d = length((p - at) * vec2(1.0, 1.08)) / size;
	color = mix(color, soil_light * 1.35, (1.0 - smoothstep(1.25, 1.7, d)) * 0.45);
	color += glow_color * light * (1.0 - smoothstep(0.9, 2.4, d)) * 0.55;
	float inside = 1.0 - smoothstep(0.85, 1.05, d);
	vec3 deep = mix(vec3(0.015, 0.008, 0.005), glow_color * 0.75, light * smoothstep(1.0, 0.1, d) * 0.55);
	color = mix(color, deep, inside);
	alpha = max(alpha, inside);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * SPAN;
	float t = TIME * (1.0 - still);
	float breath = 0.5 + 0.5 * sin(t * 1.7);
	float h = height_at(p);
	float e = 0.22;
	vec2 tilt = vec2(height_at(p + vec2(e, 0.0)) - height_at(p - vec2(e, 0.0)),
		height_at(p + vec2(0.0, e)) - height_at(p - vec2(0.0, e)));
	float lit = clamp(1.0 + dot(tilt, vec2(0.62, 0.78)) * 2.6, 0.35, 1.6);
	float body = smoothstep(0.02, 0.22, h);

	float wide = length(p - vec2(0.7, 0.95)) / (radius_of_mound() + 0.5);
	float alpha = (1.0 - smoothstep(0.62, 1.12, wide)) * 0.45;
	vec3 color = soil_dark * 0.25;
	vec3 ground = mix(soil_dark, soil_light, 0.55 + 0.45 * noise(p * 1.4 + seed));
	color = mix(color, ground * lit, body);
	alpha = max(alpha, body * 0.94);
	// Three sizes of pellets, thinning out towards the rim.
	float spread = 1.0 - smoothstep(0.55, 1.18, length(p) / radius_of_mound());
	for (int layer = 0; layer < layers && spread > 0.0; layer++) {
		float scale = 1.9 + float(layer) * 0.8;
		vec3 grain = pellets(p * scale + float(layer) * 13.7, spread * 0.92);
		vec3 tint = mix(soil_dark * 1.15, soil_light * 1.3, grain.y);
		color = mix(color, tint * (0.45 + 0.75 * grain.x) * mix(1.0, lit, 0.7), grain.z);
		alpha = max(alpha, grain.z * step(0.001, spread));
	}
	float light = (0.22 + 0.5 * bustle + 0.12 * breath) * (1.0 - cold);
	hole(p, vec2(0.0), 1.18, light, color, alpha);
	for (int i = 0; i < 4; i++) {
		float open = smoothstep(0.2 + float(i) * 0.2, 0.3 + float(i) * 0.2, growth);
		if (open <= 0.0) {
			continue;
		}
		float turn = seed * 3.0 + float(i) * 2.3;
		vec2 at = vec2(cos(turn), sin(turn)) * (2.9 + 0.5 * hash(vec2(float(i), seed)));
		hole(p, at, 0.52 * open, light * (0.6 + 0.4 * sin(t * 1.3 + float(i) * 2.0)), color, alpha);
	}
	COLOR = vec4(color, alpha);
}
