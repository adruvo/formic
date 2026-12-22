shader_type canvas_item;
// Soil, moss, moisture and rocks of one map. Rendered once into a texture by
// GroundPainter, so it may be expensive. terrain.r = rock, terrain.g = flood plain, terrain.a = stream.

uniform sampler2D terrain : filter_linear, repeat_disable;
uniform vec2 grid = vec2(96.0, 60.0);
uniform vec2 nest = vec2(0.5, 0.5);
uniform vec3 soil_dark = vec3(0.2, 0.14, 0.08);
uniform vec3 soil_light = vec3(0.4, 0.28, 0.17);
uniform vec3 rock_color = vec3(0.5, 0.45, 0.4);
uniform vec3 moss_color = vec3(0.35, 0.48, 0.18);
uniform float moss_amount = 0.3;
uniform float moisture = 0.2;
uniform float seed = 0.0;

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

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p;
		a *= 0.5;
	}
	return v;
}

// Blurred terrain: the cells of the grid melt into round stones.
vec2 ground_kind(vec2 cell, float radius) {
	vec2 sum = vec2(0.0);
	float weight = 0.0;
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			vec2 o = vec2(float(x), float(y));
			float w = exp(-dot(o, o) * 0.35);
			vec4 kinds = texture(terrain, (cell + o * radius * 0.5) / grid);
			sum += vec2(kinds.r, max(kinds.g, kinds.a)) * w;
			weight += w;
		}
	}
	return sum / weight;
}

float rock_height(vec2 cell) {
	float base = ground_kind(cell, 1.15).r;
	base += (fbm(cell * 0.55 + seed) - 0.5) * 0.24;
	base += (noise(cell * 2.6 + seed) - 0.5) * 0.05;
	return base;
}

// Voronoi distance to the nearest cell border, for clods and cracks.
float clods(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = 8.0;
	float b = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 q = o + vec2(hash(i + o), hash(i + o + 71.3)) - f;
			float d = dot(q, q);
			if (d < a) {
				b = a;
				a = d;
			} else if (d < b) {
				b = d;
			}
		}
	}
	return sqrt(b) - sqrt(a);
}

void fragment() {
	vec2 cell = UV * grid;
	float broad = fbm(cell * 0.11 + seed * 3.1);
	float grain = fbm(cell * 0.8 + seed);
	float fine = noise(cell * 7.0);
	float clod = clods(cell * 0.9 + fbm(cell * 0.4) * 1.6);
	vec3 color = mix(soil_dark, soil_light, clamp(broad * 0.75 + grain * 0.55 - 0.18, 0.0, 1.0));
	color *= 0.86 + 0.16 * smoothstep(0.0, 0.22, clod) + (fine - 0.5) * 0.16;
	// Relief: light comes from the upper left.
	float e = 0.12;
	float slope = fbm((cell + vec2(e, e)) * 0.8 + seed) - fbm((cell - vec2(e, e)) * 0.8 + seed);
	color *= 1.0 - slope * 1.5;
	// Round grains of sand and dark crumbs, a few of them, each at its own place and size.
	vec2 spot = floor(cell * 5.0);
	float speck = hash(spot + seed);
	vec2 off = vec2(hash(spot + 5.1), hash(spot + 9.7)) * 0.4 + 0.3;
	float grain_size = 0.22 + 0.24 * hash(spot + 3.3);
	float dot_shape = smoothstep(grain_size, grain_size * 0.45, distance(fract(cell * 5.0), off));
	color += vec3(0.20, 0.16, 0.11) * step(0.965, speck) * (0.5 + fine) * dot_shape;
	color *= 1.0 - 0.45 * step(speck, 0.03) * dot_shape;

	// Damp hollows: darker and a little cooler, with a faint sheen.
	float wet = smoothstep(0.62 - moisture * 0.36, 0.9 - moisture * 0.36, fbm(cell * 0.09 + 17.0 + seed));
	color = mix(color, color * vec3(0.56, 0.62, 0.68), wet * 0.85);
	color += vec3(0.10, 0.13, 0.15) * wet * smoothstep(0.58, 0.8, fbm(cell * 0.5 + 40.0)) * (0.4 + moisture);

	vec2 wide = ground_kind(cell, 3.4);
	float plain = smoothstep(0.3, 0.7, ground_kind(cell, 1.3).g + (fbm(cell * 0.5) - 0.5) * 0.3);
	vec3 bed = mix(soil_dark * 0.75, vec3(0.30, 0.33, 0.31), 0.35 + 0.4 * noise(cell * 1.3));
	bed *= 0.85 + 0.2 * sin(cell.x * 1.6 + fbm(cell * 0.3) * 9.0);
	color = mix(color, bed, plain * 0.9);

	// Moss grows in patches and likes the foot of stones.
	float patches = fbm(cell * 0.16 + 90.0 + seed);
	float tufts = noise(cell * 3.4) * 0.6 + noise(cell * 8.0) * 0.4;
	float moss = smoothstep(0.74 - moss_amount * 0.38, 0.86 - moss_amount * 0.34, patches + wide.r * 0.28 * moss_amount);
	moss *= smoothstep(0.2, 0.55, tufts + moss * 0.3) * (1.0 - plain);
	vec3 green = moss_color * (0.45 + 0.75 * tufts);
	float d = distance(cell, nest * grid);
	float bare = smoothstep(4.0, 9.0, d);
	color = mix(color, green, moss * 0.85 * bare);

	// Trodden, paler earth around the nest.
	color = mix(color, soil_light * (0.95 + 0.3 * fine), smoothstep(8.5, 3.5, d + (grain - 0.5) * 3.0) * 0.6);

	// Rocks: soft contact shadow, lit top, dark foot, lichen.
	float shadow = smoothstep(0.30, 0.62, ground_kind(cell - vec2(0.85, 1.15), 1.5).r);
	color *= 1.0 - shadow * 0.62;
	float r = rock_height(cell);
	float rock = smoothstep(0.475, 0.525, r);
	vec2 s = vec2(0.34, 0.0);
	vec2 tilt = vec2(rock_height(cell + s) - rock_height(cell - s), rock_height(cell + s.yx) - rock_height(cell - s.yx));
	float lit = dot(tilt, normalize(vec2(-0.6, -0.8)));
	float top = smoothstep(0.5, 0.95, r);
	vec3 stone = rock_color * (0.62 + fbm(cell * 1.3 + 7.0) * 0.55);
	stone *= 0.78 + 0.3 * top;
	stone *= clamp(1.0 - lit * 1.9, 0.4, 1.75);
	stone *= 0.8 + 0.2 * smoothstep(0.02, 0.09, clods(cell * 0.33 + fbm(cell * 0.7) * 0.9));
	float lichen = smoothstep(0.60, 0.72, fbm(cell * 0.7 + 130.0 + seed) + moss_amount * 0.12);
	stone = mix(stone, moss_color * (0.6 + 0.5 * tufts), lichen * 0.55);
	color = mix(color, stone, rock);
	color *= 1.0 - 0.45 * smoothstep(0.07, 0.0, abs(r - 0.475));
	COLOR = vec4(color, 1.0);
}
