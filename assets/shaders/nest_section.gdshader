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
	color *= 1.0 + 0.34 * (1.0 - smoothstep(0.0, 16.0, hollow)) * (1.0 - mask);
	color = mix(color, vec3(0.86, 0.62, 0.38), (1.0 - smoothstep(0.0, 4.0, abs(hollow - 2.0))) * 0.55 * step(0.5, float(count)));
	color = mix(color, wall, mask);
	vec2 middle = at - 0.5;
	color *= 1.0 - 0.42 * dot(middle, middle);
	COLOR = vec4(color, 1.0);
}
