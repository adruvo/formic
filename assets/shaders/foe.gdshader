shader_type canvas_item;
// Rivals of the colony, one quad each, drawn with the same light as the ants: beetle,
// raider, spider, antlion in its pit, rival nest, stag beetle and the web of a spider.
// INSTANCE_CUSTOM: x = distance of the last move in local units, y = tick of that move,
// z = kind (EnemySwarm, 6 = web), w = random phase.
// COLOR: r = health 0..1, g = how fresh the last hit is, a = visibility of a dead body.

uniform float now = 0.0;
uniform float glide_ticks = 4.0;
uniform float still = 0.0;
uniform float far = 0.0;

varying vec4 data;
varying float walking;

void vertex() {
	data = INSTANCE_CUSTOM;
	float f = clamp(mod(now - data.y, 1024.0) / glide_ticks, 0.0, 1.0);
	VERTEX *= 1.0 + far * 0.22;
	VERTEX.x += data.x * (f - 1.0);
	walking = (f < 1.0 && data.x > 0.001) ? 1.0 : 0.0;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float segment(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

float line(float d, float w, float aa) {
	return 1.0 - smoothstep(w, w + aa * 1.6, d);
}

void put(vec3 tint, float mask, inout vec3 color, inout float alpha) {
	color = mix(color, tint, mask);
	alpha = max(alpha, mask);
}

// A rounded, shiny part. gloss sets how tight and strong the highlight is.
void dome(vec2 p, vec2 c, vec2 r, vec3 tint, vec3 light, float gloss, float aa, inout vec3 color, inout float alpha) {
	vec2 q = (p - c) / r;
	float d2 = dot(q, q);
	float mask = 1.0 - smoothstep(1.0 - aa * 3.0, 1.0 + aa * 3.0, d2);
	vec3 n = vec3(q, sqrt(max(1.0 - d2, 0.0)));
	float lit = max(dot(n, light), 0.0);
	float back = pow(1.0 - n.z, 3.0) * 0.3;
	vec3 shaded = tint * (0.34 + 0.86 * lit + back) + vec3(1.0, 0.97, 0.9) * pow(lit, 26.0) * gloss;
	shaded *= 1.0 - 0.45 * smoothstep(0.80, 1.0, d2);
	put(shaded, mask, color, alpha);
}

// Six or eight jointed legs. reach is (length to the knee, length to the foot).
float legs_of(vec2 p, int pairs, float x0, float gap, vec2 root, vec2 reach, float fan, float gait) {
	float best = 10.0;
	for (int i = 0; i < pairs * 2; i++) {
		float side = i < pairs ? 1.0 : -1.0;
		int index = i % pairs;
		float row = float(index) - float(pairs - 1) * 0.5;
		float turn = ((index + (i < pairs ? 0 : 1)) % 2 == 0) ? gait : -gait;
		vec2 hip = vec2(x0 + row * gap, root.y * side);
		vec2 knee = hip + vec2(row * fan + turn * 0.05, reach.x * side);
		vec2 foot = knee + vec2(row * fan * 1.1 + turn * 0.12, reach.y * side);
		best = min(best, segment(p, hip, knee) - 0.014);
		best = min(best, segment(p, knee, foot) + 0.004);
	}
	return best;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.1;
	int kind = int(data.z + 0.5);
	float t = TIME * (1.0 - still);
	float aa = fwidth(p.x) * 1.1;
	vec2 ux = normalize(dFdx(p) + vec2(1e-6, 0.0));
	vec2 uy = vec2(-ux.y, ux.x);
	vec3 light = normalize(vec3(-0.5 * ux - 0.62 * uy, 0.72));
	vec2 s = p - (0.09 * ux + 0.13 * uy);
	float dead = 1.0 - step(0.001, COLOR.r);
	float gait = sin(t * 15.0 + data.w * 6.283) * walking;
	vec3 color = vec3(0.02, 0.01, 0.015);
	float alpha = 0.0;

	if (kind == 0) {
		// Beetle: violet wing cases with a green sheen, a seam, ridges and golden spots.
		alpha = max((1.0 - smoothstep(0.75, 1.5, length(s / vec2(0.62, 0.42)))) * 0.6, 0.0);
		float legs = legs_of(p, 3, 0.02, 0.24, vec2(0.0, 0.22), vec2(0.24, 0.20), 0.16, gait);
		put(vec3(0.13, 0.07, 0.18), line(legs, 0.032, aa), color, alpha);
		for (int i = 0; i < 2; i++) {
			float side = i == 0 ? 1.0 : -1.0;
			vec2 knob = vec2(0.86, 0.26 * side + 0.03 * sin(t * 5.0 + side));
			put(vec3(0.20, 0.12, 0.26), line(segment(p, vec2(0.62, 0.08 * side), knob), 0.014, aa), color, alpha);
			put(vec3(0.75, 0.55, 0.25), line(length(p - knob), 0.045, aa), color, alpha);
		}
		dome(p, vec2(0.60, 0.0), vec2(0.15, 0.17), vec3(0.20, 0.13, 0.27), light, 0.5, aa, color, alpha);
		dome(p, vec2(0.40, 0.0), vec2(0.18, 0.29), vec3(0.36, 0.22, 0.52), light, 0.6, aa, color, alpha);
		vec2 q = (p - vec2(-0.14, 0.0)) / vec2(0.50, 0.38);
		float sheen = 0.5 + 0.5 * sin(dot(p, light.xy) * 7.0 + 1.5);
		vec3 shell = mix(vec3(0.42, 0.20, 0.66), vec3(0.20, 0.50, 0.58), sheen * 0.75);
		float ridge = abs(fract(abs(p.y) * 11.0 + q.x * q.x * 0.8) - 0.5);
		shell *= 0.80 + 0.35 * smoothstep(0.05, 0.4, ridge);
		dome(p, vec2(-0.14, 0.0), vec2(0.50, 0.38), shell, light, 0.8, aa, color, alpha);
		float inside = 1.0 - smoothstep(0.86, 0.98, length(q));
		float spots = 10.0;
		for (int i = 0; i < 3; i++) {
			vec2 at = vec2(-0.40 + float(i) * 0.24, 0.17 + 0.05 * float(i % 2));
			spots = min(spots, length((vec2(p.x, abs(p.y)) - at) / vec2(1.0, 0.8)) - 0.012 * float(i));
		}
		color = mix(color, vec3(0.98, 0.74, 0.32) * (0.6 + 0.5 * light.z), line(spots, 0.045, aa) * inside);
		color *= 1.0 - 0.75 * line(abs(p.y), 0.010, aa) * inside * step(p.x, 0.30);
		float eye = length(vec2(p.x, abs(p.y)) - vec2(0.66, 0.11));
		put(vec3(1.0, 0.82, 0.45), line(eye, 0.026, aa), color, alpha);
	} else if (kind == 1) {
		// Raider: a lean, dark red ant with thorns on its back and pale eyes.
		alpha = (1.0 - smoothstep(0.6, 1.6, length(s / vec2(0.62, 0.22)))) * 0.62;
		float legs = legs_of(p, 3, 0.03, 0.11, vec2(0.0, 0.05), vec2(0.25, 0.22), 0.15, gait);
		put(vec3(0.30, 0.05, 0.07), line(legs, 0.030, aa), color, alpha);
		vec2 m = vec2(p.x, abs(p.y));
		float jaw = min(segment(m, vec2(0.42, 0.07), vec2(0.60, 0.13)), segment(m, vec2(0.60, 0.13), vec2(0.70, 0.02)));
		put(vec3(0.95, 0.70, 0.42), line(jaw, 0.026, aa), color, alpha);
		float feel = min(segment(m, vec2(0.38, 0.08), vec2(0.50, 0.25)), segment(m, vec2(0.50, 0.25), vec2(0.74, 0.30)));
		put(vec3(0.30, 0.05, 0.07), line(feel, 0.012, aa), color, alpha);
		float thorn = min(segment(m, vec2(0.05, 0.08), vec2(-0.06, 0.19)), segment(m, vec2(-0.08, 0.05), vec2(-0.18, 0.13)));
		put(vec3(0.95, 0.70, 0.42), line(thorn, 0.016, aa) * (1.0 - far), color, alpha);
		// From afar the thorns would make a flower of it: a black, heavy body instead.
		vec3 night = vec3(0.17, 0.03, 0.09);
		dome(p, vec2(0.02, 0.0), vec2(0.19, 0.11) + far * 0.03, mix(vec3(0.62, 0.10, 0.12), night, far), light, 0.5, aa, color, alpha);
		float band = smoothstep(0.3, 0.7, abs(fract((p.x + 0.42) * 6.5) - 0.5) * 2.0);
		vec3 rear = mix(mix(vec3(0.24, 0.03, 0.07), vec3(0.74, 0.13, 0.15), band), night, far);
		dome(p, vec2(-0.40, 0.0), vec2(0.29, 0.19) + far * vec2(0.07, 0.09), rear, light, 0.7, aa, color, alpha);
		dome(p, vec2(0.33, 0.0), vec2(0.16, 0.17) + far * 0.03, mix(vec3(0.72, 0.13, 0.14), night * 1.6, far), light, 0.5, aa, color, alpha);
		put(vec3(1.0, 0.90, 0.60), line(length(m - vec2(0.38, 0.11)), 0.030, aa), color, alpha);
	} else if (kind == 2) {
		// Spider: long bent legs with rings, a round body with a pale cross, eight eyes.
		alpha = (1.0 - smoothstep(0.5, 1.6, length((s - vec2(-0.16, 0.0)) / vec2(0.42, 0.32)))) * 0.62;
		float leg_shadow = legs_of(s, 4, 0.16, 0.085, vec2(0.0, 0.07), vec2(0.40, 0.38), 0.27, gait);
		alpha = max(alpha, line(leg_shadow, 0.03, 0.03) * 0.4);
		float legs = legs_of(p, 4, 0.16, 0.085, vec2(0.0, 0.07), vec2(0.40, 0.38), 0.27, gait);
		float rings = step(0.5, fract(length(p - vec2(0.15, 0.0)) * 6.0));
		put(mix(vec3(0.20, 0.15, 0.13), vec3(0.62, 0.47, 0.34), rings), line(legs, 0.027, aa), color, alpha);
		dome(p, vec2(0.20, 0.0), vec2(0.21, 0.17), vec3(0.36, 0.27, 0.22), light, 0.3, aa, color, alpha);
		float fur = noise(p * 26.0);
		vec3 back = mix(vec3(0.17, 0.12, 0.12), vec3(0.42, 0.29, 0.23), fur * 0.8);
		vec2 q = p - vec2(-0.26, 0.0);
		float mark = min(length(q / vec2(1.0, 0.28)) - 0.17, length((q - vec2(0.05, 0.0)) / vec2(0.3, 1.0)) - 0.15);
		back = mix(back, vec3(0.92, 0.84, 0.70), line(mark, 0.0, aa * 1.5));
		dome(p, vec2(-0.26, 0.0), vec2(0.35, 0.29), back, light, 0.35, aa, color, alpha);
		vec2 m = vec2(p.x, abs(p.y));
		put(vec3(0.12, 0.08, 0.08), line(segment(m, vec2(0.38, 0.06), vec2(0.50, 0.03)), 0.030, aa), color, alpha);
		float eyes = min(length(m - vec2(0.35, 0.035)) - 0.012, min(length(m - vec2(0.31, 0.09)), length(m - vec2(0.37, 0.09))));
		put(vec3(1.0, 0.45, 0.30), line(eyes, 0.017, aa), color, alpha);
	} else if (kind == 3) {
		// Antlion: a funnel of loose sand that keeps sliding, two jaws at the bottom.
		float r = length(p);
		float a = atan(p.y, p.x);
		float edge = 0.94 + 0.05 * noise(vec2(a * 3.0, data.w * 9.0));
		float inside = 1.0 - smoothstep(edge - 0.05, edge, r);
		float slope = dot(normalize(p + 1e-5), -normalize(light.xy));
		float slide = noise(vec2(a * 14.0, r * 9.0 + t * 1.4)) * 0.5 + noise(vec2(a * 40.0, r * 24.0 + t * 2.4)) * 0.5;
		vec3 sand = mix(vec3(0.30, 0.20, 0.12), vec3(0.80, 0.62, 0.38), 0.5 + 0.42 * slope);
		sand *= (0.35 + 0.65 * smoothstep(0.05, 0.8, r)) * (0.8 + 0.4 * slide);
		put(sand, inside, color, alpha);
		float lip = smoothstep(0.10, 0.0, abs(r - edge + 0.03));
		put(vec3(0.86, 0.70, 0.46) * (0.75 - 0.3 * slope), lip * 0.8, color, alpha);
		put(vec3(0.05, 0.03, 0.02), 1.0 - smoothstep(0.12, 0.30, r), color, alpha);
		float snap = 0.5 + 0.5 * sin(t * 7.0 + data.w * 20.0);
		snap = snap * snap * snap;
		vec2 m = vec2(p.x, abs(p.y));
		vec2 bend = vec2(0.16, 0.20 - 0.10 * snap);
		float jaw = min(segment(m, vec2(-0.05, 0.06), bend), segment(m, bend, vec2(0.36, 0.05 - 0.03 * snap)));
		dome(p, vec2(-0.08, 0.0), vec2(0.15, 0.13), vec3(0.44, 0.28, 0.18), light, 0.4, aa, color, alpha);
		put(vec3(0.62, 0.30, 0.16), line(jaw, 0.034, aa), color, alpha);
		put(vec3(1.0, 0.60, 0.30), line(length(m - vec2(-0.02, 0.07)), 0.022, aa), color, alpha);
	} else if (kind == 4) {
		// Rival nest: a dark red mound with thorns and glowing holes that crumbles.
		float r = length(p);
		float a = atan(p.y, p.x);
		float hurt = 1.0 - COLOR.r;
		float rough = noise(p * 6.0 + data.w * 40.0);
		float edge = 0.80 + 0.16 * (rough - 0.5) - hurt * 0.10;
		alpha = (1.0 - smoothstep(0.7, 1.05, length(s))) * 0.6;
		float mask = 1.0 - smoothstep(edge - 0.03, edge + 0.01, r);
		vec2 e = vec2(0.03, 0.0);
		vec2 lean = vec2(noise((p + e) * 7.0) - noise((p - e) * 7.0), noise((p + e.yx) * 7.0) - noise((p - e.yx) * 7.0));
		vec3 n = normalize(vec3(p * 0.9 + lean * 1.6, 0.75));
		vec3 clay = mix(vec3(0.24, 0.08, 0.08), vec3(0.62, 0.24, 0.17), noise(p * 14.0) * 0.6 + rough * 0.4);
		put(clay * (0.35 + 0.95 * max(dot(n, light), 0.0)), mask, color, alpha);
		for (int i = 0; i < 7; i++) {
			float turn = float(i) / 7.0 * 6.283 + data.w * 6.0;
			vec2 out_dir = vec2(cos(turn), sin(turn));
			float far_end = 0.98 - 0.25 * hurt * step(3.5, float(i));
			float thorn = segment(p, out_dir * 0.60, out_dir * far_end);
			float taper = 0.055 * (1.0 - smoothstep(0.55, 1.0, dot(p, out_dir)));
			put(vec3(0.86, 0.66, 0.44) * (0.6 + 0.4 * dot(vec3(out_dir, 0.6), light)), line(thorn, taper, aa), color, alpha);
		}
		float pulse = 0.7 + 0.3 * sin(t * 2.6 + data.w * 9.0);
		for (int i = 0; i < 4; i++) {
			float turn = float(i) * 2.1 + data.w * 11.0;
			vec2 at = i == 0 ? vec2(0.0) : vec2(cos(turn), sin(turn)) * 0.45;
			float size = i == 0 ? 0.20 : 0.095;
			float hole = length(p - at);
			put(vec3(1.0, 0.34, 0.14) * pulse, (1.0 - smoothstep(size, size * 1.9, hole)) * 0.55 * mask, color, alpha);
			put(vec3(0.04, 0.01, 0.01), line(hole, size, aa), color, alpha);
		}
		float crack = abs(noise(p * 4.5 + 3.0) - 0.5) + abs(noise(p * 9.0) - 0.5) * 0.3;
		put(vec3(1.0, 0.45, 0.16), (1.0 - smoothstep(0.0, 0.07 * hurt + 0.001, crack)) * mask * step(0.05, hurt), color, alpha);
	} else if (kind == 5) {
		// Stag beetle: bronze armor and antlers.
		alpha = (1.0 - smoothstep(0.7, 1.5, length((s + vec2(0.1, 0.0)) / vec2(0.60, 0.36)))) * 0.65;
		float legs = legs_of(p, 3, -0.04, 0.22, vec2(0.0, 0.20), vec2(0.24, 0.22), 0.17, gait);
		put(vec3(0.10, 0.06, 0.05), line(legs, 0.034, aa), color, alpha);
		vec2 m = vec2(p.x, abs(p.y));
		float grip = 0.03 * sin(t * 3.0 + data.w * 9.0);
		float horn = min(segment(m, vec2(0.52, 0.10), vec2(0.72, 0.25 + grip)), segment(m, vec2(0.72, 0.25 + grip), vec2(0.96, 0.10 + grip)));
		horn = min(horn, segment(m, vec2(0.76, 0.24 + grip), vec2(0.78, 0.12 + grip)) + 0.012);
		put(vec3(0.46, 0.15, 0.08), line(horn, 0.042, aa), color, alpha);
		put(vec3(0.95, 0.55, 0.30), line(horn + 0.022, 0.012, aa), color, alpha);
		dome(p, vec2(0.46, 0.0), vec2(0.15, 0.23), vec3(0.30, 0.16, 0.10), light, 0.6, aa, color, alpha);
		dome(p, vec2(0.27, 0.0), vec2(0.17, 0.32), vec3(0.44, 0.25, 0.13), light, 0.7, aa, color, alpha);
		float sheen = 0.5 + 0.5 * sin(dot(p, light.xy) * 6.0 + 2.0);
		vec3 shell = mix(vec3(0.38, 0.17, 0.08), vec3(0.72, 0.48, 0.20), sheen);
		shell *= 0.85 + 0.3 * smoothstep(0.1, 0.45, abs(fract(abs(p.y) * 12.0) - 0.5));
		dome(p, vec2(-0.27, 0.0), vec2(0.48, 0.34), shell, light, 0.9, aa, color, alpha);
		color *= 1.0 - 0.75 * line(abs(p.y), 0.010, aa) * step(p.x, 0.12) * step(-0.72, p.x);
		put(vec3(1.0, 0.80, 0.40), line(length(m - vec2(0.52, 0.16)), 0.026, aa), color, alpha);
	} else {
		// Web: threads that only catch the light here and there.
		float r = length(p);
		float a = atan(p.y, p.x) + data.w;
		float spokes = abs(fract(a / 6.283 * 11.0) - 0.5) / 11.0 * 6.283 * r;
		float wave = 0.03 * cos(fract(a / 6.283 * 11.0) * 6.283);
		float rings = abs(fract((r + wave) * 7.0) - 0.5) / 7.0;
		float thread = max(line(spokes, 0.006, aa), line(rings, 0.005, aa) * step(0.1, r));
		float glint = 0.35 + 0.65 * smoothstep(0.4, 0.8, noise(p * 3.0 + vec2(t * 0.2, 0.0)));
		color = vec3(0.92, 0.95, 1.0);
		alpha = thread * glint * (1.0 - smoothstep(0.75, 1.0, r)) * 0.6;
	}
	if (kind < 6) {
		// From afar danger glows: a red rim around everything that bites.
		if (kind != 3 && kind != 4) {
			vec2 bulk = kind == 1 ? vec2(0.92, 0.56) : vec2(0.86, 0.62);
			float ring = length((p + vec2(0.04, 0.0)) / bulk);
			float ember = (1.0 - smoothstep(0.62, 1.12, ring)) * far * (1.0 - dead);
			float under = ember * (1.0 - alpha);
			color = mix(color, vec3(1.0, 0.16, 0.10), under);
			alpha = max(alpha, ember * (kind == 1 ? 0.95 : 0.72));
			color *= 1.0 + 0.25 * far;
		}
		color = mix(color, vec3(1.0, 0.93, 0.80), COLOR.g * 0.55);
		color = mix(color, vec3(dot(color, vec3(0.3, 0.5, 0.2))) * vec3(0.7, 0.62, 0.55), dead * 0.8);
	}
	COLOR = vec4(color, alpha * COLOR.a);
}
