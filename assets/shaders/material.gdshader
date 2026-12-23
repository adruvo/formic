shader_type canvas_item;
// Gives a panel the material it is made of. It multiplies the color of the style box, so one
// shader serves every size and color. Children keep their own look.
// 0 wood, 1 leaf, 2 cut soil, 3 wax

uniform int kind = 0;
uniform vec2 area = vec2(400.0, 200.0);
uniform float seed = 0.0;

varying vec2 at;

void vertex() {
	at = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seed) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Clods of three sizes, each turned against the other, so no grid shows through.
float crumbs(vec2 p) {
	mat2 turn = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	vec2 q = turn * p * 2.1 + 7.0;
	return 0.5 * noise(p) + 0.3 * noise(q) + 0.2 * noise(turn * q * 2.0 + 3.0);
}

void fragment() {
	vec3 color = COLOR.rgb;
	if (kind == 0) {
		// Long fibres that bend around a knot, and a lighter upper edge.
		vec2 knot = vec2(area.x * 0.78, area.y * 0.36);
		vec2 away = (at - knot) / vec2(150.0, 38.0);
		float bend = 26.0 * exp(-dot(away, away)) * sign(away.y + 0.001);
		float line = noise(vec2(at.x * 0.0042, (at.y + bend) * 0.085 + noise(at * 0.007) * 2.4));
		float fibre = noise(vec2(at.x * 0.02, (at.y + bend) * 0.55));
		float dark = smoothstep(0.42, 0.50, line) * (1.0 - smoothstep(0.50, 0.60, line));
		color *= 0.90 + 0.20 * line + 0.10 * (fibre - 0.5);
		color *= 1.0 - 0.20 * dark;
		color *= mix(vec3(1.09, 1.06, 1.0), vec3(0.90, 0.88, 0.88), clamp(at.y / area.y, 0.0, 1.0));
	} else if (kind == 1) {
		// A leaf: a rib along the middle, side veins that leave it, small cells between.
		float middle = area.y * (0.52 + 0.05 * sin(at.x / area.x * 3.0));
		float off = at.y - middle;
		float rib = 1.0 - smoothstep(1.5, 3.5, abs(off));
		float side = abs(fract((at.x - abs(off) * 0.85) / 64.0) - 0.5) * 64.0;
		float vein = 1.0 - smoothstep(0.6, 2.4, side);
		color *= 0.90 + 0.18 * noise(at * 0.03) + 0.08 * noise(at * 0.21);
		color *= off < 0.0 ? 1.07 : 0.95;
		color = mix(color, color * 1.35 + 0.03, max(rib * 0.8, vein * 0.42));
	} else if (kind == 2) {
		// Soil cut with a spade: layers, crumbs lit from above, small stones, grass on top.
		float layer = noise(vec2(at.x * 0.004, at.y * 0.028 + noise(at * 0.012) * 1.6));
		color *= 0.78 + 0.40 * layer;
		float relief = crumbs(at * 0.085) - crumbs((at + vec2(1.4, 2.6)) * 0.085);
		color *= 1.0 + clamp(relief * 1.5, -0.26, 0.30);
		color *= 0.95 + 0.10 * noise(at * 0.62);
		vec2 cell = floor(at / 34.0);
		vec2 spot = (fract(at / 34.0) - 0.25 - 0.5 * vec2(hash(cell), hash(cell + 9.0))) * 34.0;
		float size = 2.0 + 5.0 * hash(cell + 4.0);
		vec2 round_spot = spot * vec2(0.8, 1.2) + (noise(at * 0.3) - 0.5) * 1.6;
		float there = step(0.66, hash(cell + 2.0));
		float far = length(round_spot);
		float shade = 1.0 - smoothstep(size - 1.0, size + 3.0, length(round_spot - vec2(0.8, 2.2)));
		color *= 1.0 - 0.42 * shade * there;
		float stone = (1.0 - smoothstep(size - 1.0, size + 0.6, far)) * there;
		float lit = 0.92 - dot(round_spot, vec2(0.35, 0.85)) / size * 0.38;
		color = mix(color, vec3(0.47, 0.39, 0.31) * lit * (0.75 + 0.4 * hash(cell + 6.0)), stone);
		float edge = 9.0 + 5.0 * noise(vec2(at.x * 0.11, 1.0)) + 3.0 * noise(vec2(at.x * 0.6, 3.0));
		color = mix(vec3(0.33, 0.44, 0.16) * (0.8 + 0.5 * noise(at * 0.3)), color, smoothstep(edge - 1.5, edge + 1.5, at.y));
	} else {
		// Wax: a faint comb under a soft shine.
		vec2 q = at / 26.0;
		vec2 r = vec2(1.0, 1.732);
		vec2 a = mod(q, r) - r * 0.5;
		vec2 b = mod(q - r * 0.5, r) - r * 0.5;
		vec2 g = abs(dot(a, a) < dot(b, b) ? a : b);
		float hex = max(g.x, dot(g, r * 0.5));
		color *= 1.0 - 0.13 * smoothstep(0.42, 0.49, hex);
		color *= mix(1.12, 0.90, clamp(at.y / area.y, 0.0, 1.0));
	}
	COLOR.rgb = color;
}
