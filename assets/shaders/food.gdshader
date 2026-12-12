shader_type canvas_item;
// A little heap of crumbs. INSTANCE_CUSTOM: x = fill 0..1, y = random, z = kind.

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
