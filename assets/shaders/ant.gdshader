shader_type canvas_item;
// One quad per ant (or enemy), drawn procedurally: shadow, three body parts, wiggling legs,
// feelers and the crumb it carries. The vertex stage glides the ant from its last
// position to its new one, so the simulation only has to move it 15 times a second.
// INSTANCE_CUSTOM: x = distance of the last move in local units, y = tick of that move,
// z = flags (1 carries food, 2 selected, 4 beetle, 8 * rule number), w = random phase.

uniform float now = 0.0;
uniform float glide_ticks = 4.0;
uniform vec3 food_color : source_color = vec3(0.7, 0.88, 0.3);
uniform float still = 0.0;
// The map points out the ants of one rule: they glow, the others step back.
uniform int spot_rule = 0;
uniform float spot = 0.0;
uniform vec3 spot_color : source_color = vec3(1.0, 0.95, 0.8);

varying vec4 data;
varying float walking;

void vertex() {
	data = INSTANCE_CUSTOM;
	float f = clamp((now - data.y) / glide_ticks, 0.0, 1.0);
	VERTEX.x += data.x * (f - 1.0);
	walking = (f < 1.0 && data.x > 0.001) ? 1.0 : 0.0;
}

float ellipse(vec2 p, vec2 c, vec2 r) {
	return length((p - c) / r) - 1.0;
}

float segment(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

float body(vec2 p, float beetle) {
	float ant = min(ellipse(p, vec2(-0.36, 0.0), vec2(0.27, 0.19)),
		min(ellipse(p, vec2(0.02, 0.0), vec2(0.17, 0.12)), ellipse(p, vec2(0.3, 0.0), vec2(0.14, 0.14))));
	float shell = min(ellipse(p, vec2(-0.1, 0.0), vec2(0.5, 0.36)), ellipse(p, vec2(0.46, 0.0), vec2(0.17, 0.2)));
	return mix(ant, shell, beetle);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.1;
	int flags = int(data.z + 0.5);
	float carries = float(flags & 1);
	float selected = float((flags >> 1) & 1);
	float beetle = float((flags >> 2) & 1);
	int rule = flags >> 3;
	float shown = rule > 0 && rule == spot_rule ? spot : 0.0;
	float faded = rule > 0 && rule != spot_rule ? spot : 0.0;
	float swing = sin(TIME * 26.0 * (1.0 - still) + data.w * 6.283) * walking;
	float aa = fwidth(p.x) * 1.2;

	float legs = 10.0;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float x0 = -0.14 + fi * 0.17 - beetle * 0.1;
		float lean = (fi - 1.0) * 0.16 + swing * 0.13 * (mod(fi, 2.0) < 0.5 ? 1.0 : -1.0);
		float reach = 0.4 + beetle * 0.14;
		legs = min(legs, segment(p, vec2(x0, 0.0), vec2(x0 + lean, reach)));
		legs = min(legs, segment(p, vec2(x0, 0.0), vec2(x0 - lean, -reach)));
	}
	legs = min(legs, segment(p, vec2(0.36, 0.05), vec2(0.6, 0.22 + swing * 0.04)));
	legs = min(legs, segment(p, vec2(0.36, -0.05), vec2(0.6, -0.22 - swing * 0.04)));
	float leg_mask = 1.0 - smoothstep(0.03, 0.03 + aa, legs);

	float d = body(p, beetle);
	float body_mask = 1.0 - smoothstep(0.0, aa * 4.0, d);
	float shadow = 1.0 - smoothstep(-0.1, 0.35, body(p - vec2(0.07, 0.11), beetle));

	// No two ants look the same: some are darker, some a little redder.
	float shade = fract(data.w * 7.31);
	vec3 tint = COLOR.rgb * mix(vec3(0.74, 0.68, 0.62), vec3(1.1, 1.08, 1.04), shade);
	tint = mix(tint, COLOR.rgb, beetle);
	vec3 color = tint * (0.78 + 0.3 * smoothstep(0.0, -0.9, d));
	color += vec3(1.0) * smoothstep(0.25, 0.0, length(p - vec2(-0.3 + beetle * 0.1, -0.07))) * 0.3;
	color = mix(color, tint * 0.45, beetle * smoothstep(0.03, 0.0, abs(p.y)) * step(p.x, 0.3));
	vec3 leg_color = tint * 0.62;
	// A dark rim keeps every ant readable on bright ground and inside a crowd.
	float rim = 1.0 - smoothstep(0.16, 0.16 + aa * 4.0, d);

	float alpha = max(shadow * 0.42, rim * 0.5);
	vec3 out_color = vec3(0.0);
	out_color = mix(out_color, leg_color, leg_mask);
	alpha = max(alpha, leg_mask);
	out_color = mix(out_color, color, body_mask);
	alpha = max(alpha, body_mask);

	// The crumb is held high in front of the head, with its own shadow and shine.
	vec2 held = p - vec2(0.62, sin(TIME * 13.0 * (1.0 - still) + data.w * 6.283) * 0.03 * walking);
	float lump = length(held) - 0.014 * sin(atan(held.y, held.x) * 5.0 + data.w * 20.0);
	float under = (1.0 - smoothstep(0.2, 0.4, length(held - vec2(0.05, 0.08)))) * carries;
	out_color = mix(out_color, vec3(0.0), under * 0.45 * (1.0 - body_mask));
	alpha = max(alpha, under * 0.5);
	float crumb = (1.0 - smoothstep(0.25, 0.25 + aa * 2.0, lump)) * carries;
	vec3 food = food_color * (0.72 + 0.5 * smoothstep(0.3, 0.0, length(held + vec2(0.07, 0.08))));
	food += vec3(0.5) * smoothstep(0.1, 0.0, length(held + vec2(0.09, 0.1)));
	out_color = mix(out_color, food, crumb);
	alpha = max(alpha, crumb);

	float ring = smoothstep(0.08, 0.0, abs(length(p) - 0.88)) * selected;
	out_color = mix(out_color, vec3(1.0), ring);
	alpha = max(alpha, ring);
	// Body and legs turn light, with a soft halo that still shows through a crowd.
	float lit = max(body_mask, leg_mask) * shown * (1.0 - crumb);
	float halo = (1.0 - smoothstep(0.0, 0.75, d)) * shown * (1.0 - crumb);
	out_color = mix(out_color, spot_color, max(lit * 0.72, halo * halo * (1.0 - lit)));
	alpha = max(alpha, halo * halo * 0.7);
	COLOR = vec4(out_color * (1.0 - 0.4 * faded), alpha * COLOR.a * (1.0 - 0.5 * faded));
}
