shader_type canvas_item;
// A cut through the ground: sky and grass on top, layers of soil below, and the chambers and
// tunnels of the nest in it. Without chambers it is the plain cut soil behind the game.
// Painted into a texture, it does not run every frame.

const int MOST = 8;

uniform vec2 area = vec2(1920.0, 1080.0);
// Where the ground begins. 0 and less: no sky.
uniform float surface = 0.0;
// Middle and half size of each chamber, and how far it is dug (0..1).
uniform vec4 chambers[MOST];
uniform float dug[MOST];
// How full of its stores each chamber is (0..1). Every chapter leaves something else.
uniform float stores[MOST];
// From, to; the tunnel is dug as far as the chamber it leads to.
uniform vec4 tunnels[MOST];
uniform int count = 0;
uniform vec2 gate = vec2(960.0, 150.0);

varying vec2 at;

void vertex() {
	at = UV;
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

float fbm(vec2 p) {
	return noise(p) * 0.5 + noise(p * 2.1 + 7.0) * 0.28 + noise(p * 4.3 + 3.0) * 0.15 + noise(p * 9.1) * 0.07;
}

float along(vec2 p, vec2 a, vec2 b, out float t) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	t = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * t);
}

float blend(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

vec3 soil(vec2 p) {
	float depth = clamp((p.y - surface) / (area.y - surface), 0.0, 1.0);
	float wave = (fbm(p * vec2(0.0035, 0.006)) - 0.5) * 0.30;
	float d = depth + wave * smoothstep(0.0, 0.12, depth);
	vec3 color = mix(vec3(0.24, 0.150, 0.085), vec3(0.46, 0.275, 0.145), smoothstep(0.05, 0.13, d));
	color = mix(color, vec3(0.52, 0.345, 0.20), smoothstep(0.27, 0.31, d));
	color = mix(color, vec3(0.38, 0.215, 0.135), smoothstep(0.48, 0.54, d));
	color = mix(color, vec3(0.27, 0.175, 0.155), smoothstep(0.74, 0.80, d));
	color *= 0.80 + 0.40 * fbm(p * vec2(0.012, 0.03));
	color *= 0.90 + 0.20 * noise(p * 0.35);
	// Stones, lit from above.
	for (int layer = 0; layer < 2; layer++) {
		float grid = layer == 0 ? 118.0 : 46.0;
		vec2 cell = floor(p / grid);
		vec2 spot = (fract(p / grid) - 0.3 - 0.4 * vec2(hash(cell), hash(cell + 9.0))) * grid;
		float size = grid * (0.05 + 0.14 * hash(cell + 4.0));
		float r = length(spot * vec2(0.8, 1.15)) + (noise(p * 0.12) - 0.5) * size * 0.5;
		float stone = (1.0 - smoothstep(size - 1.5, size + 1.0, r)) * step(0.60, hash(cell + 2.0));
		vec3 rock = mix(vec3(0.36, 0.32, 0.29), vec3(0.62, 0.54, 0.45), hash(cell + 6.0)) * (1.0 - spot.y / size * 0.35);
		color *= 1.0 - 0.35 * (1.0 - smoothstep(size, size * 1.5, length((spot - vec2(0.0, size * 0.35)) * vec2(0.8, 1.15)))) * step(0.60, hash(cell + 2.0));
		color = mix(color, rock, stone * 0.92);
	}
	// Fine roots hang from the grass.
	float root = abs(noise(vec2(p.x * 0.022 + noise(p * 0.02) * 0.7, p.y * 0.003 + 4.0)) - 0.5);
	color = mix(color, vec3(0.66, 0.50, 0.32), (1.0 - smoothstep(0.004, 0.013, root)) * (1.0 - smoothstep(0.02, 0.30, depth)) * 0.6);
	return color;
}

vec3 sky(vec2 p) {
	float h = clamp(p.y / max(surface, 1.0), 0.0, 1.0);
	vec3 color = mix(vec3(0.16, 0.24, 0.27), vec3(0.93, 0.66, 0.34), h * h);
	float far = surface * (0.62 + 0.22 * noise(vec2(p.x * 0.006, 2.0)) + 0.10 * noise(vec2(p.x * 0.05, 5.0)));
	color = mix(color, vec3(0.30, 0.34, 0.20), smoothstep(far - 3.0, far + 3.0, p.y) * 0.8);
	return color;
}

// Grains thrown on a heap: color number in x, light on the grain in y, 0 in z for a gap.
vec3 grains(vec2 p, float cell_size, vec2 shape) {
	vec2 g = p / cell_size;
	vec2 base = floor(g);
	vec3 best = vec3(0.0);
	float top = -1.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = base + vec2(float(x), float(y));
			vec2 middle = c + 0.2 + 0.6 * vec2(hash(c + 1.7), hash(c + 5.3));
			float turn = hash(c + 8.1) * 6.2832;
			vec2 d = g - middle;
			vec2 r = vec2(cos(turn) * d.x + sin(turn) * d.y, cos(turn) * d.y - sin(turn) * d.x) / shape;
			float inside = dot(r, r);
			float order = hash(c + 3.9);
			if (inside < 1.0 && order > top) {
				top = order;
				float lit = 0.62 - 0.5 * d.y / shape.x + 0.25 * sqrt(1.0 - inside) - 0.35 * smoothstep(0.55, 1.0, inside);
				best = vec3(hash(c + 11.0), lit, 1.0);
			}
		}
	}
	return best;
}

vec3 heap(int kind, vec2 p, float depth) {
	vec3 g;
	vec3 color;
	if (kind == 1) {
		// Moss, with the first eggs in it.
		color = mix(vec3(0.10, 0.17, 0.05), vec3(0.42, 0.56, 0.17), noise(p * vec2(0.5, 0.22)) * noise(p * 0.11) * 1.7);
		color *= 1.15 - 0.6 * smoothstep(0.0, 26.0, depth);
		g = grains(p + 40.0, 19.0, vec2(0.40, 0.25));
		return mix(color, vec3(0.93, 0.87, 0.74) * g.y * 1.15, g.z * step(0.62, g.x) * step(depth, 17.0));
	}
	if (kind == 2) {
		// Wing cases of beetles.
		g = grains(p, 25.0, vec2(0.66, 0.42));
		color = mix(vec3(0.17, 0.07, 0.13), vec3(0.07, 0.13, 0.14), g.x) * (0.35 + g.y * 1.2);
		color += vec3(0.42, 0.46, 0.44) * pow(clamp(g.y, 0.0, 1.0), 9.0) * 0.55;
	} else if (kind == 4) {
		// A wall of clay tablets with letters pressed into them.
		vec2 brick = p / vec2(37.0, 17.0);
		brick.x += 0.5 * mod(floor(brick.y), 2.0);
		vec2 q = fract(brick);
		vec2 id = floor(brick);
		float edge = smoothstep(0.0, 0.07, q.x) * smoothstep(1.0, 0.93, q.x) * smoothstep(0.0, 0.14, q.y) * smoothstep(1.0, 0.86, q.y);
		color = mix(vec3(0.62, 0.33, 0.19), vec3(0.76, 0.45, 0.27), hash(id)) * (0.55 + 0.45 * edge) * (1.12 - 0.3 * q.y);
		vec2 mark = vec2(q.x * 9.0, q.y);
		float stroke = step(0.35, hash(id + floor(mark.x) * 7.0)) * step(0.30, abs(fract(mark.x + (q.y - 0.5) * (hash(id + floor(mark.x)) - 0.5) * 1.6) - 0.5) * 2.0);
		color *= 1.0 - 0.45 * (1.0 - stroke) * step(1.0, mark.x) * step(mark.x, 8.0) * step(0.28, q.y) * step(q.y, 0.72);
		return color;
	} else if (kind == 3) {
		g = grains(p, 11.0, vec2(0.68, 0.34));
		color = mix(vec3(0.78, 0.54, 0.20), vec3(0.95, 0.76, 0.38), g.x) * g.y * 1.15;
	} else if (kind == 5) {
		// White threads of the mushrooms.
		float thread = abs(noise(p * vec2(0.09, 0.14)) - 0.5) * abs(noise(p * 0.23 + 8.0) - 0.5);
		color = mix(vec3(0.42, 0.46, 0.44), vec3(0.19, 0.145, 0.12), smoothstep(0.0, 0.05, thread));
		return color * (1.0 - 0.5 * smoothstep(0.0, 30.0, depth));
	} else if (kind == 6) {
		// Cocoons, and warm light on them.
		g = grains(p, 21.0, vec2(0.62, 0.33));
		color = mix(vec3(0.90, 0.77, 0.55), vec3(0.98, 0.90, 0.74), g.x) * g.y * 1.12;
	} else {
		g = grains(p, 14.0, vec2(0.58, 0.40));
		vec3 pale = mix(vec3(0.60, 0.50, 0.30), vec3(0.50, 0.58, 0.22), step(0.62, g.x));
		color = mix(pale, vec3(0.42, 0.25, 0.14), step(0.86, g.x)) * g.y * 1.2;
	}
	return mix(vec3(0.07, 0.04, 0.025), color, g.z) * (1.0 - 0.45 * smoothstep(4.0, 60.0, depth));
}

// Lays the stores of a chamber on its floor. place: from its middle, in pixels.
vec3 furnish(vec3 wall, int kind, vec2 p, vec2 place, vec2 reach, float full) {
	float across = abs(place.x) / reach.x;
	float bottom = reach.y * pow(max(1.0 - pow(min(across, 1.0), 3.2), 0.0), 1.0 / 2.6);
	float side = smoothstep(0.66, 1.0, across);
	float high = 13.0 + 74.0 * side + (noise(vec2(p.x * 0.045, 3.0 + float(kind))) - 0.5) * (12.0 + 18.0 * side);
	if (kind == 4) {
		high = floor(high / 17.0) * 17.0 + 8.0;
	}
	// Towards the tunnel the heap runs out.
	float out_there = smoothstep(0.93, 1.12, across);
	float line = bottom + 6.0 - high * full + 150.0 * out_there * out_there;
	float depth = place.y - line;
	vec3 color = wall;
	// Light that the stores give back to the room.
	vec3 glow = kind == 5 ? vec3(0.05, 0.15, 0.15) : vec3(0.34, 0.20, 0.07);
	glow *= kind == 5 || kind == 6 ? 0.85 : 0.35;
	color += glow * full * exp(-max(-depth, 0.0) / 46.0) * (1.0 - out_there);
	color *= 1.0 - 0.45 * full * exp(-max(-depth, 0.0) / 7.0) * step(depth, 0.0);
	if (kind == 5) {
		// Mushrooms with a light of their own.
		float pitch = 31.0;
		for (int n = -1; n <= 1; n++) {
			float slot = floor(p.x / pitch) + float(n);
			float tall = (15.0 + 30.0 * hash(vec2(slot, 4.0))) * full * (0.55 + 0.75 * side);
			float foot = (slot + 0.25 + 0.5 * hash(vec2(slot, 9.0))) * pitch;
			vec2 m = vec2(p.x - foot, -depth);
			float stem = smoothstep(2.6, 1.4, abs(m.x - sin(m.y * 0.09) * 2.0)) * step(-4.0, m.y) * step(m.y, tall);
			vec2 c = (m - vec2(0.0, tall)) / vec2(6.0 + tall * 0.26, 4.0 + tall * 0.17);
			float cap = smoothstep(1.06, 0.94, length(c)) * step(-0.25, c.y);
			color += vec3(0.05, 0.20, 0.20) * exp(-dot(c, c) * 0.35) * full * (1.0 - out_there);
			color = mix(color, vec3(0.62, 0.74, 0.68), stem * 0.9);
			color = mix(color, mix(vec3(0.16, 0.42, 0.42), vec3(0.66, 0.90, 0.80), clamp(c.y + 0.2 - c.x * 0.3, 0.0, 1.0)), cap);
		}
	}
	if (kind == 2) {
		// The horn of the stag beetle leans in the corner.
		vec2 h = place - vec2(reach.x * 0.965, bottom * 0.0 + 6.0);
		float bend = length(h + vec2(46.0, 4.0)) - 50.0;
		float along_horn = clamp((h.y + 58.0) / 92.0, 0.0, 1.0);
		float horn = 1.0 - smoothstep(-1.0, 1.0, abs(bend) - 1.5 - 9.0 * along_horn);
		horn *= step(-58.0, h.y) * step(h.x, 40.0) * step(-30.0, h.x) * full;
		color = mix(color, mix(vec3(0.16, 0.07, 0.04), vec3(0.80, 0.50, 0.32), smoothstep(7.0, -7.0, bend + 3.0) * 0.85), horn);
	}
	return mix(color, heap(kind, p, depth), smoothstep(-1.0, 1.0, depth) * step(0.001, full));
}

void fragment() {
	vec2 p = at * area;
	vec3 color = soil(p);
	float hill = 0.0;
	if (surface > 0.0) {
		// The mound around the entrance, and blades of grass.
		float away = (p.x - gate.x) / 190.0;
		hill = 58.0 * exp(-away * away) * (1.0 - 0.55 * exp(-pow((p.x - gate.x) / 20.0, 2.0)));
		float ground = surface - hill + (noise(vec2(p.x * 0.02, 1.0)) - 0.5) * 12.0;
		float blade = noise(vec2(p.x * 0.24, 3.0)) * noise(vec2(p.x * 0.05, 8.0)) * 58.0 * (1.0 - exp(-away * away * 1.4));
		float grass = smoothstep(ground - blade - 1.0, ground - blade + 1.0, p.y);
		float inside = smoothstep(ground - 1.0, ground + 2.0, p.y);
		vec3 mound = mix(vec3(0.62, 0.41, 0.22), vec3(0.34, 0.20, 0.11), clamp((p.y - ground) / 60.0, 0.0, 1.0)) * (0.8 + 0.4 * noise(p * 0.4));
		color = mix(color, mound, exp(-away * away * 1.6) * (1.0 - smoothstep(surface - 8.0, surface + 26.0, p.y)));
		vec3 green = vec3(0.36, 0.50, 0.16) * (0.65 + 0.7 * noise(vec2(p.x * 0.24, 3.0)));
		float turf = (1.0 - smoothstep(4.0, 16.0, p.y - ground)) * (1.0 - exp(-away * away * 1.4));
		color = mix(color, green * 0.8, turf);
		color = mix(mix(sky(p), green, grass), color, inside);
	}
	float wobble = (fbm(p * 0.018) - 0.5) * 34.0 + (noise(p * 0.09) - 0.5) * 7.0;
	float hollow = 1000.0;
	float planned = 1000.0;
	for (int i = 0; i < count; i++) {
		vec2 q = (p - chambers[i].xy) / chambers[i].zw;
		float box = pow(pow(abs(q.x), 3.2) + pow(abs(q.y), 2.6), 1.0 / 2.9);
		float room = (box - 1.0) * min(chambers[i].z, chambers[i].w) + wobble;
		float t;
		float way = along(p + vec2((noise(p * 0.012) - 0.5) * 50.0, (noise(p * 0.012 + 40.0) - 0.5) * 40.0), tunnels[i].xy, tunnels[i].zw, t) - 21.0 + wobble * 0.22;
		float open = dug[i];
		if (open > 0.0) {
			float grown = room + (1.0 - open) * 150.0;
			float dig = way + step(open * 1.6, t) * 1000.0;
			hollow = blend(hollow, blend(grown, dig, 24.0), 14.0);
		}
		planned = min(planned, room + open * 1000.0);
	}
	// Rooms that are not dug yet: only a darker, damp spot.
	color *= 1.0 - 0.34 * (1.0 - smoothstep(-16.0, 10.0, planned));
	float mask = 1.0 - smoothstep(-1.5, 1.5, hollow);
	// The back wall of a room, warm from the light that falls in from the front.
	float deep = clamp(-hollow / 80.0, 0.0, 1.0);
	vec3 wall = mix(vec3(0.13, 0.075, 0.045), vec3(0.40, 0.245, 0.135), sqrt(deep));
	wall *= 0.82 + 0.36 * fbm(p * 0.03 + 9.0);
	for (int i = 0; i < count; i++) {
		vec2 place = p - chambers[i].xy;
		vec2 reach = chambers[i].zw;
		if (stores[i] > 0.0 && abs(place.x) < reach.x + 60.0 && abs(place.y) < reach.y + 30.0) {
			wall = furnish(wall, i, p, place, reach, stores[i]);
		}
	}
	color *= 1.0 + 0.34 * (1.0 - smoothstep(0.0, 16.0, hollow)) * (1.0 - mask);
	color = mix(color, vec3(0.86, 0.62, 0.38), (1.0 - smoothstep(0.0, 4.0, abs(hollow - 2.0))) * 0.55 * step(0.5, float(count)));
	color = mix(color, wall, mask);
	vec2 middle = at - 0.5;
	color *= 1.0 - 0.42 * dot(middle, middle);
	COLOR = vec4(color, 1.0);
}
