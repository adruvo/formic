shader_type canvas_item;
// One quad per ant, drawn procedurally: soft shadow, three rounded body parts lit from the
// upper left, six jointed legs in a tripod gait, bent feelers, jaws and the crumb it
// carries. The vertex stage glides the ant from its last position to its new one, so the
// simulation only has to move it 15 times a second.
// INSTANCE_CUSTOM: x = distance of the last move in local units, y = tick of that move,
// z = flags (1 carries food, 2 selected, 8 * rule number), w = random phase.

uniform float now = 0.0;
uniform float glide_ticks = 4.0;
uniform vec3 food_color : source_color = vec3(0.7, 0.88, 0.3);
uniform float still = 0.0;
// 0 close up, 1 the whole map in view: small ants get bigger, bolder and brighter.
uniform float far = 0.0;
// Rule numbers from here on belong to soldiers.
uniform int soldier_from = 8;
// The map points out the ants of one rule: they glow, the others step back.
uniform int spot_rule = 0;
uniform float spot = 0.0;
uniform vec3 spot_color : source_color = vec3(1.0, 0.95, 0.8);

varying vec4 data;
varying float walking;

void vertex() {
	data = INSTANCE_CUSTOM;
	float f = clamp((now - data.y) / glide_ticks, 0.0, 1.0);
	VERTEX *= 1.0 + far * 0.34;
	VERTEX.x += data.x * (f - 1.0);
	walking = (f < 1.0 && data.x > 0.001) ? 1.0 : 0.0;
}

float ellipse(vec2 p, vec2 c, vec2 r) {
	return length((p - c) / r) - 1.0;
}

float segment(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

// Paints one rounded part over what is there. light is the direction in local space.
void dome(vec2 p, vec2 c, vec2 r, vec3 tint, vec3 light, float aa, inout vec3 color, inout float alpha) {
	vec2 q = (p - c) / r;
	float d2 = dot(q, q);
	float mask = 1.0 - smoothstep(1.0 - aa * 3.0, 1.0 + aa * 3.0, d2);
	vec3 n = vec3(q, sqrt(max(1.0 - d2, 0.0)));
	float lit = max(dot(n, light), 0.0);
	float shine = pow(lit, 22.0) * 0.55;
	float back = pow(1.0 - n.z, 3.0) * 0.22;
	vec3 shaded = tint * (0.42 + 0.78 * lit + back) + vec3(1.0, 0.96, 0.86) * shine;
	color = mix(color, shaded, mask);
	alpha = max(alpha, mask);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.1;
	int flags = int(data.z + 0.5);
	float carries = float(flags & 1);
	float selected = float((flags >> 1) & 1);
	int rule = flags >> 3;
	float soldier = rule >= soldier_from ? 1.0 : 0.0;
	float shown = rule > 0 && rule == spot_rule ? spot : 0.0;
	float faded = rule > 0 && rule != spot_rule ? spot : 0.0;
	float t = TIME * (1.0 - still);
	float stride = t * 24.0 + data.w * 6.283;
	float aa = fwidth(p.x) * 1.1;
	// The light and the shadow stay where the sun is, however the ant turns.
	vec2 ux = normalize(dFdx(p) + vec2(1e-6, 0.0));
	vec2 uy = vec2(-ux.y, ux.x);
	vec3 light = normalize(vec3(-0.5 * ux - 0.62 * uy, 0.72));
	vec2 drop = 0.10 * ux + 0.15 * uy;

	float gait = sin(stride) * walking;
	float bob = sin(stride * 2.0) * 0.012 * walking;
	float legs = 10.0;
	float leg_shadow = 10.0;
	for (int i = 0; i < 6; i++) {
		float side = i < 3 ? 1.0 : -1.0;
		float row = float(i % 3) - 1.0;
		// Tripod gait: front and back of one side move with the middle of the other.
		float turn = (i % 2 == 0) ? gait : -gait;
		vec2 hip = vec2(0.03 + row * 0.10, 0.05 * side);
		vec2 knee = hip + vec2(row * 0.13 + turn * 0.05, (0.23 + 0.02 * soldier) * side);
		vec2 foot = knee + vec2(row * 0.14 + turn * 0.13, 0.20 * side);
		float leg = min(segment(p, hip, knee) - 0.012, segment(p, knee, foot));
		legs = min(legs, leg);
		leg_shadow = min(leg_shadow, segment(p - drop * 0.8, knee, foot));
	}
	float wave = sin(t * (5.0 + data.w * 4.0) + data.w * 30.0) * 0.05;
	for (int i = 0; i < 2; i++) {
		float side = i == 0 ? 1.0 : -1.0;
		vec2 root = vec2(0.40, 0.06 * side);
		vec2 bend = root + vec2(0.09, 0.15 * side + wave * 0.4);
		legs = min(legs, segment(p, root, bend) - 0.004);
		legs = min(legs, segment(p, bend, bend + vec2(0.19, 0.05 * side + wave * side)) + 0.004);
	}
	float thick = 0.026 + 0.018 * far;
	float leg_mask = 1.0 - smoothstep(thick, thick + aa * 1.6, legs);

	vec2 head = vec2(0.31 + 0.02 * soldier, bob);
	vec2 head_size = vec2(0.135, 0.135) + soldier * vec2(0.035, 0.065);
	vec2 belly = vec2(-0.37, -bob);
	vec2 belly_size = vec2(0.27, 0.195) - soldier * vec2(0.02, 0.02);
	vec2 s = p - drop;
	float cover = min(ellipse(s, belly, belly_size), min(ellipse(s, vec2(0.02, 0.0), vec2(0.17, 0.11)), ellipse(s, head, head_size)));
	float shadow = 1.0 - smoothstep(-0.35, 0.65 + far * 0.4, cover);
	shadow = max(shadow * (0.62 + 0.12 * far), (1.0 - smoothstep(0.0, 0.09, leg_shadow)) * 0.3);

	// No two ants look the same: some are darker, some a little redder.
	float shade = fract(data.w * 7.31);
	vec3 tint = COLOR.rgb * mix(vec3(0.80, 0.72, 0.64), vec3(1.10, 1.07, 1.03), max(shade, far * 0.7));
	vec3 dark = tint * vec3(0.40, 0.32, 0.28);
	vec3 color = vec3(0.03, 0.015, 0.01);
	float alpha = shadow;

	// A dark rim keeps every ant readable on bright ground and inside a crowd.
	float d = min(ellipse(p, belly, belly_size), min(ellipse(p, vec2(0.02, 0.0), vec2(0.17, 0.11)), ellipse(p, head, head_size)));
	float rim = 1.0 - smoothstep(0.20, 0.24 + aa * 5.0, d);
	alpha = max(alpha, rim * 0.72);
	color = mix(color, mix(dark * 1.5, tint * 0.72, far), leg_mask);
	alpha = max(alpha, leg_mask);

	// Jaws: small tongs for a worker, big hooks for a soldier.
	float open = 0.03 + 0.03 * soldier + 0.02 * sin(t * 6.0 + data.w * 40.0) * (1.0 - carries);
	float jaw = 10.0;
	for (int i = 0; i < 2; i++) {
		float side = i == 0 ? 1.0 : -1.0;
		vec2 root = head + vec2(head_size.x * 0.75, 0.06 * side);
		vec2 bend = root + vec2(0.08 + 0.06 * soldier, (open + 0.02) * side);
		jaw = min(jaw, segment(p, root, bend));
		jaw = min(jaw, segment(p, bend, bend + vec2(0.05 + 0.04 * soldier, -(open + 0.03) * side)));
	}
	float jaw_size = 0.018 + 0.012 * soldier;
	float jaw_mask = 1.0 - smoothstep(jaw_size, jaw_size + aa * 1.5, jaw);
	color = mix(color, dark, jaw_mask);
	alpha = max(alpha, jaw_mask);

	dome(p, vec2(0.02, 0.0), vec2(0.17, 0.11), tint * 0.92, light, aa, color, alpha);
	dome(p, vec2(-0.13, 0.0), vec2(0.05, 0.05), tint * 0.7, light, aa, color, alpha);
	// The belly is banded and a bit translucent, like a drop of honey.
	float bands = smoothstep(0.35, 0.75, abs(fract((p.x - belly.x) * 7.5 + 0.2) - 0.5) * 2.0);
	vec3 honey = mix(tint * vec3(0.66, 0.54, 0.44), tint * vec3(1.06, 1.0, 0.92), mix(bands, 1.0, far * 0.6));
	dome(p, belly, belly_size, honey, light, aa, color, alpha);
	dome(p, head, head_size, tint * mix(vec3(0.98), vec3(0.86, 0.74, 0.66), soldier), light, aa, color, alpha);
	float eyes = min(length(p - head - vec2(0.045, head_size.y * 0.66)), length(p - head - vec2(0.045, -head_size.y * 0.66)));
	color = mix(color, vec3(0.05, 0.03, 0.02), 1.0 - smoothstep(0.030, 0.030 + aa, eyes));

	// The crumb is held high in front of the head, with its own shadow and shine.
	vec2 held = p - vec2(0.60, bob * 2.0);
	float lump = length(held) - 0.016 * sin(atan(held.y, held.x) * 5.0 + data.w * 20.0);
	float size = 0.215 + 0.05 * far;
	float under = (1.0 - smoothstep(size * 0.7, size * 1.7, length(held - drop * 0.8))) * carries;
	color = mix(color, vec3(0.02, 0.03, 0.0), under * 0.6 * (1.0 - alpha * 0.4));
	alpha = max(alpha, under * 0.62);
	float crumb = (1.0 - smoothstep(size, size + aa * 1.8, lump)) * carries;
	vec2 bump = held / size;
	vec3 round_n = vec3(bump, sqrt(max(1.0 - dot(bump, bump), 0.0)));
	float glow = max(dot(round_n, light), 0.0);
	vec3 food = food_color * (0.50 + 0.72 * glow) + vec3(1.0, 1.0, 0.8) * pow(glow, 18.0) * 0.55;
	food = mix(food, food_color * 0.3, (1.0 - smoothstep(0.0, aa * 2.0, size - lump)) * 0.5);
	color = mix(color, food, crumb);
	alpha = max(alpha, crumb);

	float ring = smoothstep(0.05 + aa, 0.03, abs(length(p) - 0.9)) * selected;
	color = mix(color, vec3(1.0), ring);
	alpha = max(alpha, ring);
	// Body and legs turn light, with a soft halo that still shows through a crowd.
	float solid = max(1.0 - smoothstep(0.0, aa * 4.0, d), leg_mask);
	float lit = solid * shown * (1.0 - crumb);
	float halo = (1.0 - smoothstep(0.0, 1.3, d)) * shown * (1.0 - crumb);
	color = mix(color, spot_color, max(lit * 0.62, halo * halo * (1.0 - lit)));
	alpha = max(alpha, halo * halo * 0.75);
	COLOR = vec4(color * (1.0 - 0.45 * faded), alpha * COLOR.a * (1.0 - 0.5 * faded));
}
