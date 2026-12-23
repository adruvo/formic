shader_type canvas_item;
// The face of an ant as a small sculpture, lit like a photograph through a macro lens. Marched
// once by tools/build_portraits.gd and tools/build_icon.gd and saved as a picture, the game
// itself never runs this.

// Who it is: 0 the old scout, 1 the queen, 2 the red queen.
uniform int who = 0;
// Where the antennae point: 0 at rest, 1 raised, -1 hanging.
uniform float mood = 0.0;
// Turn and nod of the head in radians.
uniform vec2 turn = vec2(0.42, -0.06);
// Distance of the camera: smaller is closer.
uniform float lens = 4.1;
uniform vec2 shift = vec2(0.04, -0.12);
uniform vec3 key_color = vec3(1.0, 0.74, 0.46);
uniform vec3 rim_color = vec3(0.42, 0.62, 0.74);
uniform vec3 back_color = vec3(0.150, 0.070, 0.026);
// 0: nothing behind the head (for icons with their own ground).
uniform float ground = 1.0;
uniform float pixels = 512.0;
// The head alone, without chest and legs, for the icon.
uniform bool head_only = false;

const int STEPS = 130;
const float FAR = 9.0;
const int SAMPLES = 3;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}

float fbm(vec3 p) {
	return noise(p) * 0.55 + noise(p * 2.3 + 3.1) * 0.28 + noise(p * 5.1 + 7.7) * 0.17;
}

mat3 around_y(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat3(vec3(c, 0.0, -s), vec3(0.0, 1.0, 0.0), vec3(s, 0.0, c));
}

mat3 around_x(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c, s), vec3(0.0, -s, c));
}

float ellipsoid(vec3 p, vec3 r) {
	float k = length(p / r);
	return k * (k - 1.0) / max(length(p / (r * r)), 0.0001);
}

float join(float a, float b, float k) {
	float h = max(k - abs(a - b), 0.0) / k;
	return min(a, b) - h * h * k * 0.25;
}

float carve(float a, float b, float k) {
	float h = max(k - abs(-b - a), 0.0) / k;
	return max(a, -b) + h * h * k * 0.25;
}

// A round stick from a to b that gets thinner.
float stick(vec3 p, vec3 a, vec3 b, float ra, float rb, out float t) {
	vec3 pa = p - a;
	vec3 ba = b - a;
	t = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * t) - mix(ra, rb, t);
}

// Distance, and what it is: 1 shell, 2 eye, 3 jaw, 4 feeler, 5 thorax, 6 leg, 7 bare eye spot.
vec2 pick(vec2 a, vec2 b) {
	return a.x < b.x ? a : b;
}

float jaw(vec3 p, float open) {
	// A curved blade in four pieces, teeth on its inner edge.
	float t;
	vec3 a = vec3(0.33, -0.66, 0.30);
	vec3 b = vec3(0.45 + open, -0.92, 0.46);
	vec3 c = vec3(0.32 + open * 0.8, -1.16, 0.56);
	vec3 d = vec3(0.07 + open * 0.5, -1.27, 0.60);
	float body = stick(p, a, b, 0.17, 0.155, t);
	body = join(body, stick(p, b, c, 0.155, 0.12, t), 0.08);
	body = join(body, stick(p, c, d, 0.12, 0.035, t), 0.07);
	for (int i = 0; i < 4; i++) {
		float s = float(i) / 3.0;
		vec3 root = mix(b, d, 0.35 + 0.55 * s) + vec3(-0.05, 0.05, 0.02);
		body = join(body, stick(p, root, root + vec3(-0.11, 0.055, 0.0), 0.05, 0.012, t), 0.03);
	}
	return body;
}

float feeler(vec3 p, float side, float lift, out float part) {
	float t;
	vec3 root = vec3(0.19, -0.20, 0.53);
	vec3 elbow = vec3(0.70, 0.42 + 0.30 * lift, 0.92);
	vec3 bend = vec3(1.06, 0.36 + 0.42 * lift, 1.14);
	vec3 tip = vec3(1.36, -0.02 + 0.72 * lift, 1.26);
	part = 0.0;
	float socket = length(p - root) - 0.10;
	float body = stick(p, root, elbow, 0.052, 0.068, t);
	body = join(body, socket, 0.05);
	// The old scout has lost one of them behind the elbow.
	if (who == 0 && side < 0.0) {
		vec3 stump = mix(elbow, bend, 0.22);
		float rest = stick(p, elbow, stump, 0.058, 0.05, t);
		part = step(0.75, t) * step(rest, 0.02);
		return join(body, rest + 0.012 * noise(p * 30.0) * step(0.7, t), 0.03);
	}
	float beads = stick(p, elbow, bend, 0.056, 0.060, t);
	beads -= 0.010 * sin(t * 6.2832 * 5.0 - 1.57);
	body = join(body, beads, 0.02);
	beads = stick(p, bend, tip, 0.060, 0.074, t);
	beads -= 0.013 * sin(t * 6.2832 * 5.0 - 1.57);
	return join(body, beads, 0.02);
}

vec2 scene(vec3 q) {
	vec3 p = q;
	p.yz -= vec2(0.0, 0.05);
	mat3 head_turn = around_y(turn.x) * around_x(turn.y);
	p = p * head_turn;
	vec3 m = vec3(abs(p.x), p.yz);
	float side = sign(p.x);
	float wide = who == 0 ? 1.0 : 1.07;
	// The skull: broad above, two lobes behind, narrow towards the jaws.
	float skull = ellipsoid(p - vec3(0.0, 0.05, 0.0), vec3(0.66 * wide, 0.68, 0.52));
	skull = join(skull, ellipsoid(m - vec3(0.35 * wide, 0.42, -0.10), vec3(0.36, 0.38, 0.36)), 0.22);
	skull = join(skull, ellipsoid(p - vec3(0.0, -0.50, 0.20), vec3(0.43, 0.32, 0.36)), 0.22);
	skull = join(skull, ellipsoid(m - vec3(0.32, -0.40, 0.20), vec3(0.24, 0.26, 0.26)), 0.16);
	// The dent of the forehead, the line in its middle and the plate over the mouth.
	skull = carve(skull, ellipsoid(p - vec3(0.0, 0.80, 0.02), vec3(0.17, 0.26, 0.5)), 0.20);
	skull += 0.016 * exp(-pow(p.x * 30.0, 2.0)) * smoothstep(-0.3, 0.1, p.y);
	float plate = abs(p.y + 0.44 + m.x * m.x * 1.1);
	skull += 0.012 * exp(-pow(plate * 26.0, 2.0)) * step(0.0, p.z) * (1.0 - smoothstep(0.30, 0.42, m.x));
	if (who == 0) {
		// An old cut over the brow, and dents of a long life.
		vec2 cut = vec2(p.x + 0.27 + p.y * 0.55 - 0.16, p.y - 0.34);
		skull += 0.038 * exp(-pow(cut.x * 22.0, 2.0)) * (1.0 - smoothstep(0.20, 0.30, abs(cut.y)));
		skull += 0.022 * smoothstep(0.62, 0.80, noise(p * 5.0 + 2.0));
	}
	vec2 found = vec2(skull, 1.0);
	// Eyes sit in a shallow bed on the sides.
	vec3 eye = m - vec3(0.545 * wide, 0.12, 0.30);
	eye = around_y(-0.55) * eye;
	float bed = ellipsoid(eye, vec3(0.150, 0.215, 0.21));
	found.x = carve(found.x, bed - 0.018, 0.03);
	found = pick(found, vec2(ellipsoid(eye, vec3(0.140, 0.195, 0.19)), 2.0));
	if (who > 0) {
		// Queens that have flown keep three small eyes on the forehead.
		float spots = length(p - vec3(0.0, 0.42, 0.455)) - 0.046;
		spots = min(spots, length(m - vec3(0.125, 0.53, 0.375)) - 0.044);
		found = pick(found, vec2(spots, 7.0));
	}
	found = pick(found, vec2(jaw(m, who == 2 ? 0.10 : 0.03), 3.0));
	float t;
	float palp = stick(m, vec3(0.10, -0.74, 0.34), vec3(0.13, -0.98, 0.42), 0.035, 0.022, t);
	found = pick(found, vec2(palp, 4.0));
	float cut_end;
	float lift = mood + (side > 0.0 ? 0.10 : -0.06);
	float feel = feeler(m, side, lift, cut_end);
	found = pick(found, vec2(feel, cut_end > 0.5 ? 8.0 : 4.0));
	if (head_only) {
		return found;
	}
	// Neck, chest and the first legs stay behind and do not turn with the head.
	float neck = stick(q, vec3(0.0, -0.05, -0.35), vec3(0.0, -0.25, -0.95), 0.17, 0.24, t);
	float chest = who == 0
		? ellipsoid(q - vec3(0.0, -0.42, -1.35), vec3(0.56, 0.60, 0.72))
		: ellipsoid(q - vec3(0.0, -0.30, -1.55), vec3(0.98, 0.92, 0.95));
	chest = join(chest, neck, 0.12);
	found = pick(found, vec2(chest, 5.0));
	vec3 n = vec3(abs(q.x), q.yz);
	float leg = stick(n, vec3(0.40, -0.75, -1.0), vec3(1.15, -0.72, -0.55), 0.13, 0.10, t);
	leg = join(leg, stick(n, vec3(1.15, -0.72, -0.55), vec3(1.38, -1.7, -0.25), 0.095, 0.05, t), 0.05);
	return pick(found, vec2(leg, 6.0));
}

vec3 normal_at(vec3 p) {
	vec2 e = vec2(0.0012, 0.0);
	return normalize(vec3(
		scene(p + e.xyy).x - scene(p - e.xyy).x,
		scene(p + e.yxy).x - scene(p - e.yxy).x,
		scene(p + e.yyx).x - scene(p - e.yyx).x));
}

float shadow(vec3 p, vec3 to) {
	float light = 1.0;
	float t = 0.03;
	for (int i = 0; i < 34; i++) {
		float d = scene(p + to * t).x;
		light = min(light, 9.0 * d / t);
		t += clamp(d, 0.02, 0.2);
		if (light < 0.01 || t > 3.5) {
			break;
		}
	}
	return smoothstep(0.0, 1.0, clamp(light, 0.0, 1.0));
}

float hollow(vec3 p, vec3 n) {
	float dark = 0.0;
	float weight = 1.0;
	for (int i = 1; i < 6; i++) {
		float d = 0.05 * float(i);
		dark += (d - scene(p + n * d).x) * weight;
		weight *= 0.72;
	}
	return clamp(1.0 - 1.9 * dark, 0.0, 1.0);
}

float shine(vec3 n, vec3 v, vec3 l, float rough) {
	vec3 h = normalize(v + l);
	float a = rough * rough;
	float nh = max(dot(n, h), 0.0);
	float d = nh * nh * (a * a - 1.0) + 1.0;
	float f = 0.05 + 0.95 * pow(1.0 - max(dot(h, v), 0.0), 5.0);
	return a * a / (3.14159 * d * d) * f;
}

// Height of the fine surface.
float relief(vec3 p, float kind) {
	if (kind == 2.0) {
		// Hundreds of small lenses.
		vec2 cell = vec2(p.z * 34.0, p.y * 38.0);
		cell.x += 0.5 * mod(floor(cell.y), 2.0);
		vec2 in_cell = fract(cell) - 0.5;
		return -dot(in_cell, in_cell) * 0.020;
	}
	if (kind == 7.0) {
		return 0.0;
	}
	if (kind == 3.0) {
		return noise(p * vec3(26.0, 70.0, 26.0)) * 0.003;
	}
	// Tiny pits, and lines that run up the forehead.
	float lines = noise(p * vec3(70.0, 16.0, 40.0));
	return lines * 0.0032 + noise(p * 48.0) * 0.0032 + noise(p * 13.0) * 0.008;
}

vec3 paint(vec3 p, vec3 ray) {
	float t = 2.0;
	vec2 hit = vec2(1.0, 0.0);
	bool found = false;
	for (int i = 0; i < STEPS; i++) {
		hit = scene(p + ray * t);
		if (hit.x < 0.0008 * t) {
			found = true;
			break;
		}
		t += hit.x * 0.82;
		if (t > FAR) {
			break;
		}
	}
	vec3 here = p + ray * t;
	if (!found) {
		return vec3(-1.0);
	}
	vec3 n = normal_at(here);
	vec3 local = here * (around_y(turn.x) * around_x(turn.y));
	float kind = hit.y;
	vec3 base = who == 0 ? vec3(0.098, 0.036, 0.012) : vec3(0.088, 0.021, 0.0075);
	if (who == 2) {
		base = vec3(0.098, 0.0065, 0.0035);
	}
	float rough = 0.30;
	float thin = 0.0;
	if (kind == 2.0) {
		base = who == 2 ? vec3(0.03, 0.006, 0.004) : vec3(0.012, 0.009, 0.007);
		rough = 0.13;
	} else if (kind == 3.0) {
		base = mix(base * 1.25, vec3(0.05, 0.018, 0.010), smoothstep(-0.82, -1.18, local.y));
		rough = 0.27;
		thin = 0.35;
	} else if (kind == 4.0) {
		base = base * 1.35;
		rough = 0.46;
		thin = 0.5;
	} else if (kind == 5.0 || kind == 6.0) {
		base *= 0.75;
		rough = 0.44;
	} else if (kind == 7.0) {
		base = vec3(0.16, 0.07, 0.02);
		rough = 0.10;
	} else if (kind == 8.0) {
		base = vec3(0.34, 0.20, 0.10);
		rough = 0.8;
	}
	if (kind != 2.0 && kind != 7.0) {
		float cloud = fbm(local * 3.2 + 5.0);
		base *= 0.62 + 0.75 * cloud;
		if (kind == 1.0) {
			base *= mix(1.0, 0.28, smoothstep(0.10, 0.75, local.y));
			base = mix(base, base * vec3(1.75, 1.35, 1.0), smoothstep(-0.15, -0.6, local.y));
		}
		if (who == 0) {
			// Dust of the road.
			float dust = smoothstep(0.52, 0.80, fbm(local * 7.0 + 1.0)) * smoothstep(-0.1, 0.8, n.y);
			base = mix(base, vec3(0.22, 0.17, 0.12), dust * 0.5);
			rough = mix(rough + 0.06, 0.85, dust);
		}
	}
	vec2 e = vec2(0.004, 0.0);
	float flat_height = relief(local, kind);
	vec3 slope = vec3(relief(local + e.xyy, kind), relief(local + e.yxy, kind), relief(local + e.yyx, kind)) - flat_height;
	slope = (around_y(turn.x) * around_x(turn.y)) * slope / e.x;
	n = normalize(n - (slope - n * dot(slope, n)));
	vec3 view = -ray;
	vec3 key = normalize(vec3(-0.62, 0.78, 0.66));
	vec3 rim = normalize(vec3(0.86, 0.34, -0.62));
	vec3 low = normalize(vec3(0.35, -0.7, 0.5));
	float open = hollow(here, n);
	float lit = max(dot(n, key), 0.0) * shadow(here + n * 0.01, key);
	vec3 color = base * (vec3(0.09, 0.085, 0.10) * open + key_color * lit * 2.5);
	color += base * vec3(0.55, 0.26, 0.10) * max(dot(n, low), 0.0) * open * 0.5;
	color += base * thin * key_color * (0.35 + 0.65 * pow(max(dot(ray, key), 0.0), 2.0)) * open;
	color += key_color * shine(n, view, key, rough) * lit * 1.7;
	float edge = max(dot(n, rim), 0.0);
	float dull = kind == 2.0 ? 0.25 : 1.0;
	color += dull * rim_color * edge * (0.05 + 1.15 * pow(1.0 - max(dot(n, view), 0.0), 2.2)) * open;
	color += rim_color * shine(n, view, rim, rough + 0.08) * edge * 0.8;
	// Short hairs catch the light on the outline.
	float fuzz = pow(1.0 - max(dot(n, view), 0.0), 4.0) * (0.4 + 0.6 * noise(here * 90.0));
	color += (key_color * 0.16 * smoothstep(-0.2, 0.8, n.y) + rim_color * 0.10) * fuzz * open;
	if (kind == 2.0) {
		// The mouth of the tunnel mirrors in the eyes.
		vec3 seen = reflect(ray, n);
		float window = smoothstep(0.80, 0.93, dot(seen, normalize(vec3(-0.5, 0.72, 0.62))));
		color += key_color * window * 0.55;
		color += rim_color * 0.10 * smoothstep(0.2, 0.9, seen.x);
	}
	// Behind the face it gets dark and dull.
	return mix(color, back_color * 0.3, smoothstep(5.0, 7.0, t - lens + 4.1) * 0.75);
}

vec3 behind(vec2 at) {
	float glow = exp(-dot(at - vec2(-0.55, 0.62), at - vec2(-0.55, 0.62)) * 0.8);
	vec3 color = back_color * (0.10 + 1.25 * glow);
	color *= 0.72 + 0.5 * fbm(vec3(at * 2.2, 3.0));
	float mote = smoothstep(0.90, 1.0, noise(vec3(at * 17.0, 8.0))) * 0.4;
	return color + key_color * mote * 0.10 * glow;
}

void fragment() {
	vec4 sum = vec4(0.0);
	for (int a = 0; a < SAMPLES; a++) {
		for (int b = 0; b < SAMPLES; b++) {
			vec2 jitter = (vec2(float(a), float(b)) + 0.5) / float(SAMPLES) - 0.5;
			vec2 at = (UV + jitter / pixels) * 2.0 - 1.0;
			at.y = -at.y;
			vec3 from = vec3(shift, lens);
			vec3 ray = normalize(vec3(at * 0.31, -1.0));
			vec3 color = paint(from, ray);
			float solid = 1.0;
			if (color.x < 0.0) {
				color = behind(at);
				solid = ground;
			}
			color = color * (1.0 + color * 0.12) / (1.0 + color * 0.75);
			sum += vec4(pow(max(color, vec3(0.0)), vec3(0.4545)) * solid, solid);
		}
	}
	sum /= float(SAMPLES * SAMPLES);
	float edge = 1.0 - 0.30 * smoothstep(0.7, 1.5, length(UV * 2.0 - 1.0)) * ground;
	COLOR = vec4(sum.rgb / max(sum.a, 0.001) * edge, sum.a);
}
