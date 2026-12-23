// One quad per ant, drawn procedurally: soft shadow, three rounded body parts lit from the
// upper left, six jointed legs in a tripod gait, bent feelers, jaws and the crumb it
// carries. The vertex stage glides the ant from its last position to its new one, so the
// simulation only has to move it 15 times a second.
// INSTANCE_CUSTOM: x = distance of the last move in local units, y = tick of that move (it wraps at 1024),
// z = flags (1 carries food, 2 selected, 4 the food is a toadstool, 8 * rule number), w = random phase.
// Two shaders are made of this file. Close up (ant.gdshader) every joint is there. From afar,
// and with simple effects, ant_bold.gdshader draws a small number of bold shapes: a heavy
// belly, a bright head that shows the direction, the crumb in front, and thin legs that never
// outweigh the body. It costs a third.

uniform float now = 0.0;
uniform float glide_ticks = 4.0;
uniform vec3 food_color : source_color = vec3(0.7, 0.88, 0.3);
uniform vec3 bad_color : source_color = vec3(0.86, 0.20, 0.13);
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
// An ant is long and slim: its quad is cut down to what it covers. Only the ring of an
// inspected ant and the glow of a lit rule need the whole of it.
varying float slim;
// How the limbs stand in this picture, the same for the whole ant: stride, bob, feelers, jaws.
varying flat vec4 limbs;
const float SLIM = 0.70;

void vertex() {
	data = INSTANCE_CUSTOM;
	slim = (int(data.z + 0.5) & 2) != 0 || spot > 0.0 ? 1.0 : SLIM;
	VERTEX.y *= slim;
	UV.y = (UV.y - 0.5) * slim + 0.5;
	float f = clamp(mod(now - data.y, 1024.0) / glide_ticks, 0.0, 1.0);
	VERTEX *= 1.0 + far * 0.30;
	VERTEX.x += data.x * (f - 1.0);
	walking = (f < 1.0 && data.x > 0.001) ? 1.0 : 0.0;
	float t = TIME * (1.0 - still);
	float stride = t * 24.0 + data.w * 6.283;
	limbs = vec4(sin(stride) * walking, sin(stride * 2.0) * 0.012 * walking,
		sin(t * (5.0 + data.w * 4.0) + data.w * 30.0) * 0.05, sin(t * 6.0 + data.w * 40.0));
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
	// Most of a quad lies beside this part.
	if (d2 >= 1.0 + aa * 3.0) {
		return;
	}
	float mask = 1.0 - smoothstep(1.0 - aa * 3.0, 1.0 + aa * 3.0, d2);
	vec3 n = vec3(q, sqrt(max(1.0 - d2, 0.0)));
	float lit = max(dot(n, light), 0.0);
	float shine = pow(lit, 22.0) * 0.55;
	float back = pow(1.0 - n.z, 3.0) * 0.22;
	vec3 shaded = tint * (0.42 + 0.78 * lit + back) + vec3(1.0, 0.96, 0.86) * shine;
	color = mix(color, shaded, mask);
	alpha = max(alpha, mask);
}

// The same color with more depth: darker, and more of what it is, also for blue ants.
vec3 deep(vec3 tint) {
	return tint * mix(vec3(0.16), tint, 0.86);
}

#ifdef BOLD
// The bold ant. m is mirrored, so one side stands for both.
vec4 bold(vec2 p, vec3 load, float carries, float soldier, vec3 tint, vec3 light, vec2 drop, float aa, float gait) {
	vec2 m = vec2(p.x, abs(p.y));
	float turn = p.y > 0.0 ? gait : -gait;
	float legs = segment(m, vec2(0.10, 0.06), vec2(0.34 + turn * 0.10, 0.42));
	legs = min(legs, segment(m, vec2(0.0, 0.06), vec2(-0.02 - turn * 0.12, 0.47)));
	legs = min(legs, segment(m, vec2(-0.08, 0.06), vec2(-0.32 + turn * 0.10, 0.44)));
	float feeler = segment(m, vec2(0.42, 0.08), vec2(0.74, 0.27));
	vec2 head = vec2(0.36 + 0.03 * soldier, 0.0);
	vec2 head_size = vec2(0.165, 0.160) + soldier * vec2(0.045, 0.115);
	vec2 belly = vec2(-0.45, 0.0);
	vec2 belly_size = vec2(0.40, 0.310) - soldier * vec2(0.05, 0.05);
	vec2 waist_size = vec2(0.17, 0.115);
	vec2 s = p - drop;
	float shade = min(ellipse(s, belly, belly_size), ellipse(s, vec2(0.1, 0.0), vec2(0.40, 0.20)));
	vec3 color = vec3(0.03, 0.015, 0.01);
	float alpha = (1.0 - smoothstep(-0.3, 0.7, shade)) * 0.66;
	float leg_mask = 1.0 - smoothstep(0.024, 0.024 + aa * 1.4, min(legs, feeler));
	color = mix(color, tint * 0.46, leg_mask);
	alpha = max(alpha, leg_mask * 0.86);
	float d = min(ellipse(p, belly, belly_size), min(ellipse(p, vec2(0.02, 0.0), waist_size), ellipse(p, head, head_size)));
	float rim = 1.0 - smoothstep(0.16, 0.20 + aa * 4.0, d);
	color = mix(color, vec3(0.07, 0.03, 0.015), rim);
	alpha = max(alpha, rim * 0.92);
	// Soldiers wear jaws that stick out of the head.
	float jaw = segment(m, vec2(0.50, 0.19), vec2(0.78, 0.09)) + (1.0 - soldier) * 9.0;
	float jaw_mask = 1.0 - smoothstep(0.045, 0.045 + aa * 1.5, jaw);
	color = mix(color, vec3(1.0, 0.86, 0.62), jaw_mask);
	alpha = max(alpha, jaw_mask);
	dome(p, vec2(0.02, 0.0), waist_size, tint * 0.72, light, aa, color, alpha);
	dome(p, belly, belly_size, deep(tint) * mix(0.74, 0.62, soldier), light, aa, color, alpha);
	dome(p, head, head_size, tint * mix(vec3(1.28, 1.26, 1.20), vec3(1.12, 1.05, 0.95), soldier), light, aa, color, alpha);
	vec2 held = p - vec2(0.70, 0.0);
	float size = 0.275;
	float lump = length(held);
	float edge = (1.0 - smoothstep(size + 0.05, size + 0.07 + aa * 2.0, lump)) * carries;
	color = mix(color, vec3(0.05, 0.08, 0.0), edge);
	alpha = max(alpha, edge * 0.9);
	float crumb = (1.0 - smoothstep(size, size + aa * 1.8, lump)) * carries;
	float glow = clamp(0.80 + 0.5 * dot(held / size, light.xy), 0.0, 1.4);
	color = mix(color, load * glow, crumb);
	return vec4(color, alpha);
}
#endif

void fragment() {
	vec2 p = (UV - 0.5) * 2.1;
	int flags = int(data.z + 0.5);
	float carries = float(flags & 1);
	float selected = float((flags >> 1) & 1);
	vec3 load = (flags & 4) != 0 ? bad_color : food_color;
	int rule = flags >> 3;
	float soldier = rule >= soldier_from ? 1.0 : 0.0;
	float shown = rule > 0 && rule == spot_rule ? spot : 0.0;
	float faded = rule > 0 && rule != spot_rule ? spot : 0.0;
	float aa = fwidth(p.x) * 1.1;
	// The light and the shadow stay where the sun is, however the ant turns.
	vec2 ux = normalize(dFdx(p) + vec2(1e-6, 0.0));
	vec2 uy = vec2(-ux.y, ux.x);
	vec3 light = normalize(vec3(-0.5 * ux - 0.62 * uy, 0.72));
	vec2 drop = 0.10 * ux + 0.15 * uy;

	float gait = limbs.x;
	float bob = limbs.y;
#ifdef BOLD
	vec3 plain = COLOR.rgb * mix(vec3(0.86, 0.80, 0.74), vec3(1.06, 1.03, 1.0), fract(data.w * 7.31));
	vec4 ant = bold(p, load, carries, soldier, plain, light, drop, aa, gait);
	float bright = 1.0 - smoothstep(0.0, 1.3, ellipse(p, vec2(-0.05, 0.0), vec2(0.62, 0.30)));
	float around = smoothstep(0.05 + aa, 0.03, abs(length(p) - 0.9)) * selected;
	ant.rgb = mix(ant.rgb, spot_color, max(bright * bright * shown * (1.0 - ant.a * 0.4), around));
	ant.a = max(ant.a, max(bright * bright * shown * 0.8, around));
	COLOR = vec4(ant.rgb * (1.0 - 0.45 * faded), ant.a * COLOR.a * (1.0 - 0.5 * faded));
#else
	// Both sides of an ant are alike, so only the legs on the side of this pixel are measured.
	// Those of the other side end under the body.
	float side = p.y >= 0.0 ? 1.0 : -1.0;
	vec2 ground = p - drop * 0.8;
	float ground_side = ground.y >= 0.0 ? 1.0 : -1.0;
	float legs = 10.0;
	float leg_shadow = 10.0;
	for (int i = 0; i < 3; i++) {
		float row = float(i) - 1.0;
		// Tripod gait: front and back of one side move with the middle of the other.
		float turn = i == 1 ? -gait : gait;
		vec2 hip = vec2(0.03 + row * 0.10, 0.05);
		vec2 knee = hip + vec2(row * 0.13, 0.23 + 0.02 * soldier);
		vec2 foot = knee + vec2(row * 0.14, 0.20);
		vec2 here = vec2(p.x, p.y * side);
		vec2 bent = knee + vec2(turn * side * 0.05, 0.0);
		legs = min(legs, segment(here, hip, bent) - 0.012);
		legs = min(legs, segment(here, bent, foot + vec2(turn * side * 0.18, 0.0)));
		vec2 cast = vec2(ground.x, ground.y * ground_side);
		float way = turn * ground_side;
		leg_shadow = min(leg_shadow, segment(cast, knee + vec2(way * 0.05, 0.0), foot + vec2(way * 0.18, 0.0)));
	}
	// Feelers, jaws and eyes are in front, the other pixels have nothing to do with them.
	bool front = p.x > 0.28 - aa * 2.0;
	if (front) {
		float wave = limbs.z;
		vec2 temple = vec2(0.40, 0.06 * side);
		vec2 elbow = temple + vec2(0.09, 0.15 * side + wave * 0.4);
		legs = min(legs, segment(p, temple, elbow) - 0.004);
		legs = min(legs, segment(p, elbow, elbow + vec2(0.19, 0.05 * side + wave * side)) + 0.004);
	}
	float thick = 0.026;
	float leg_mask = 1.0 - smoothstep(thick, thick + aa * 1.6, legs);

	vec2 head = vec2(0.31 + 0.02 * soldier, bob);
	vec2 head_size = vec2(0.145, 0.145) + soldier * vec2(0.035, 0.07) + far * 0.04;
	vec2 belly = vec2(-0.38, -bob);
	vec2 belly_size = vec2(0.30, 0.22) - soldier * vec2(0.02, 0.02) + far * vec2(0.09, 0.06);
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
	bool loaded = carries > 0.5 && p.x > -0.05;
	if (alpha + leg_mask <= 0.0 && !front && !loaded && selected + shown <= 0.0) {
		discard;
	}
	color = mix(color, dark * 1.5, leg_mask);
	alpha = max(alpha, leg_mask * (1.0 - 0.35 * far));

	// Jaws: small tongs for a worker, big hooks for a soldier.
	if (front) {
		float open = 0.03 + 0.03 * soldier + 0.02 * limbs.w * (1.0 - carries);
		float half_head = p.y >= bob ? 1.0 : -1.0;
		vec2 cheek = head + vec2(head_size.x * 0.75, 0.06 * half_head);
		vec2 hook = cheek + vec2(0.08 + 0.06 * soldier, (open + 0.02) * half_head);
		float jaw = segment(p, cheek, hook);
		jaw = min(jaw, segment(p, hook, hook + vec2(0.05 + 0.04 * soldier, -(open + 0.03) * half_head)));
		float jaw_size = 0.018 + 0.012 * soldier;
		float jaw_mask = 1.0 - smoothstep(jaw_size, jaw_size + aa * 1.5, jaw);
		color = mix(color, dark, jaw_mask);
		alpha = max(alpha, jaw_mask);
	}

	dome(p, vec2(0.02, 0.0), vec2(0.17, 0.11), tint * 0.92, light, aa, color, alpha);
	dome(p, vec2(-0.13, 0.0), vec2(0.05, 0.05), tint * 0.7, light, aa, color, alpha);
	// The belly is banded and a bit translucent, like a drop of honey.
	float bands = smoothstep(0.35, 0.75, abs(fract((p.x - belly.x) * 7.5 + 0.2) - 0.5) * 2.0);
	vec3 honey = mix(deep(tint) * 0.72, tint * vec3(1.06, 1.0, 0.92), mix(bands, 1.0, far * 0.6));
	dome(p, belly, belly_size, honey, light, aa, color, alpha);
	dome(p, head, head_size, tint * mix(vec3(0.98), vec3(0.86, 0.74, 0.66), soldier), light, aa, color, alpha);
	float eyes = min(length(p - head - vec2(0.045, head_size.y * 0.66)), length(p - head - vec2(0.045, -head_size.y * 0.66)));
	color = mix(color, vec3(0.05, 0.03, 0.02), 1.0 - smoothstep(0.030, 0.030 + aa, eyes));

	// The crumb is held high in front of the head, with its own shadow and shine.
	float crumb = 0.0;
	if (loaded) {
		vec2 held = p - vec2(0.60, bob * 2.0);
		float lump = length(held) - 0.016 * sin(atan(held.y, held.x) * 5.0 + data.w * 20.0);
		float size = 0.215 + 0.05 * far;
		float under = 1.0 - smoothstep(size * 0.7, size * 1.7, length(held - drop * 0.8));
		color = mix(color, vec3(0.02, 0.03, 0.0), under * 0.6 * (1.0 - alpha * 0.4));
		alpha = max(alpha, under * 0.62);
		crumb = 1.0 - smoothstep(size, size + aa * 1.8, lump);
		vec2 bump = held / size;
		vec3 round_n = vec3(bump, sqrt(max(1.0 - dot(bump, bump), 0.0)));
		float glow = max(dot(round_n, light), 0.0);
		vec3 food = load * (0.50 + 0.72 * glow) + vec3(1.0, 1.0, 0.8) * pow(glow, 18.0) * 0.55;
		food = mix(food, load * 0.3, (1.0 - smoothstep(0.0, aa * 2.0, size - lump)) * 0.5);
		color = mix(color, food, crumb);
		alpha = max(alpha, crumb);
	}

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
#endif
}
