shader_type canvas_item;
// A little heap of crumbs. INSTANCE_CUSTOM: x = fill 0..1, y = random, z = 1 for a toadstool.

varying vec4 data;

void vertex() {
	data = INSTANCE_CUSTOM;
}

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float aa = fwidth(p.x) * 1.5;
	vec3 color = vec3(0.0);
	float alpha = 0.0;
	if (data.z > 0.5) {
		// A toadstool seen from above: shadow, red cap with a pale rim, white spots.
		vec2 c = (vec2(hash(data.y * 17.0), hash(data.y * 41.0)) - 0.5) * 0.5;
		float r = 0.42 + 0.22 * data.x + 0.12 * hash(data.y * 5.0);
		vec2 q = (p - c) / r;
		alpha = (1.0 - smoothstep(0.5, 1.35, length((p - c - vec2(0.12, 0.17)) / r))) * 0.5;
		float d = length(q);
		float cap = 1.0 - smoothstep(1.0 - aa, 1.0 + aa, d);
		vec3 red = mix(vec3(0.93, 0.24, 0.14), vec3(0.62, 0.07, 0.06), smoothstep(0.2, 1.0, d));
		red *= 0.86 + 0.42 * smoothstep(0.9, 0.0, length(q + vec2(0.32, 0.38)));
		color = mix(color, mix(red, vec3(0.94, 0.86, 0.74), smoothstep(0.86, 0.95, d) * 0.6), cap);
		for (int i = 0; i < 6; i++) {
			float fi = float(i);
			float turn = fi * 1.26 + data.y * 20.0;
			vec2 at = i == 5 ? vec2(0.05, -0.04) : vec2(cos(turn), sin(turn)) * (0.52 + 0.16 * hash(fi + data.y));
			float dot_size = 0.13 + 0.07 * hash(fi * 2.3 + data.y * 3.0);
			color = mix(color, vec3(1.0, 0.96, 0.88), 1.0 - smoothstep(dot_size - aa, dot_size + aa, length(q - at)));
		}
		COLOR = vec4(color, max(alpha, cap));
	} else {
		float count = 1.0 + floor(data.x * 5.99);
		for (int i = 0; i < 6; i++) {
			float fi = float(i);
			if (fi >= count) {
				break;
			}
			vec2 c = vec2(hash(fi + data.y * 13.0), hash(fi * 3.7 + data.y * 29.0)) - 0.5;
			c *= 0.95;
			float r = 0.2 + 0.14 * hash(fi * 5.1 + data.y);
			float shade = 1.0 - smoothstep(r * 0.4, r * 1.5, length(p - c - vec2(0.06, 0.1)));
			alpha = max(alpha, shade * 0.35);
			float m = 1.0 - smoothstep(r - aa, r + aa, length(p - c));
			vec3 base = mix(COLOR.rgb, COLOR.rgb * vec3(1.25, 0.85, 0.55), hash(fi + data.y * 7.0) * 0.6);
			base *= 0.8 + 0.45 * smoothstep(r, 0.0, length(p - c + vec2(0.05, 0.07)));
			color = mix(color, base, m);
			alpha = max(alpha, m);
		}
		COLOR = vec4(color, alpha);
	}
}
