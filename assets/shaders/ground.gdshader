shader_type canvas_item;
// Shows the baked ground and adds what changes: light through the canopy, clay that the ants
// dig away, the flood, the stream, storm and frost.
// terrain.g = flood plain, .b = clay, .a = stream.

uniform sampler2D baked : filter_linear, repeat_disable;
uniform sampler2D terrain : filter_linear, repeat_disable;
uniform vec2 grid = vec2(96.0, 60.0);
uniform vec2 nest = vec2(0.5, 0.5);
uniform float flood = 0.0;
uniform float storm = 0.0;
uniform float still = 0.0;
// Leaves out what moves only for beauty: the light in the canopy, steam and glints.
uniform bool simple = false;
// 0..1: how busy the nest entrance is.
uniform float bustle = 0.0;
uniform vec3 light : source_color = vec3(1.0, 0.85, 0.63);
// 0..1: how far the frost has come, and whether this map has clay at all.
uniform float frost = 0.0;
uniform float has_clay = 0.0;
uniform bool has_water = true;
// A compost heap that keeps ants warm: xy its middle, z its radius, 0 for none.
uniform vec3 warm = vec3(0.0);
// 1 where winter never ends: snow lies on the ground in drifts.
uniform float snow = 0.0;
uniform vec3 clay_color : source_color = vec3(0.60, 0.33, 0.20);
uniform vec3 water_color = vec3(0.14, 0.40, 0.58);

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

float clay_height(vec2 cell) {
	vec2 wobble = (vec2(noise(cell * 0.8 + 11.0), noise(cell * 0.8 + 53.0)) - 0.5) * 0.9;
	vec2 at = cell + wobble;
	float sum = texture(terrain, at / grid).b * 0.4;
	sum += texture(terrain, (at + vec2(0.6, 0.0)) / grid).b * 0.15;
	sum += texture(terrain, (at - vec2(0.6, 0.0)) / grid).b * 0.15;
	sum += texture(terrain, (at + vec2(0.0, 0.6)) / grid).b * 0.15;
	sum += texture(terrain, (at - vec2(0.0, 0.6)) / grid).b * 0.15;
	return sum + (noise(cell * 2.3) - 0.5) * 0.16 + (noise(cell * 6.0) - 0.5) * 0.06;
}

// A wall of clay: cracked blocks, lit from the upper left, with a shadow at its foot.
vec3 with_clay(vec3 color, vec2 cell) {
	float cast = smoothstep(0.35, 0.65, clay_height(cell - vec2(0.7, 0.95)));
	color *= 1.0 - 0.5 * cast;
	float h = clay_height(cell);
	float mask = smoothstep(0.46, 0.52, h);
	if (mask <= 0.0) {
		return color;
	}
	vec2 e = vec2(0.28, 0.0);
	float lit = clay_height(cell + e) - clay_height(cell - e) + clay_height(cell + e.yx) - clay_height(cell - e.yx);
	float crack = abs(noise(cell * 0.75 + 5.0) - 0.5);
	crack = min(crack, abs(noise(cell * 1.3 + 60.0) - 0.5) * 1.3);
	vec3 clay = clay_color * (0.70 + 0.55 * noise(cell * 1.7)) * (0.92 + 0.16 * noise(cell * 9.0));
	clay *= clamp(1.0 + lit * 1.5, 0.5, 1.6);
	clay *= 0.62 + 0.38 * smoothstep(0.01, 0.06, crack);
	return mix(color, clay, mask);
}

void fragment() {
	vec2 cell = UV * grid;
	float t = TIME * (1.0 - still);
	vec3 color = texture(baked, UV).rgb;

	// Pools of soft light that drift a little, as if leaves moved far above.
	float glow = 0.55;
	if (!simple) {
		vec2 sway = vec2(sin(t * 0.21), cos(t * 0.17)) * 0.9;
		float canopy = noise(cell * 0.075 + sway * 0.12) * 0.65 + noise(cell * 0.19 - sway * 0.2) * 0.35;
		glow = smoothstep(0.42, 0.72, canopy) * (1.0 - storm * 0.9);
	}
	color *= mix(vec3(0.80, 0.82, 0.90), vec3(0.82) + light * 0.5, glow);

	if (has_clay > 0.5) {
		color = with_clay(color, cell);
	}

	// The nest breathes warm light when many ants carry food in.
	float d = distance(cell, nest * grid);
	color += light * vec3(0.9, 0.6, 0.3) * exp(-d * d * 0.045) * (0.10 + 0.28 * bustle);

	// The heap glows from below and steams.
	float cosy = 0.0;
	if (warm.z > 0.0) {
		float away = distance(cell, warm.xy + 0.5) / warm.z;
		cosy = 1.0 - smoothstep(0.75, 1.25, away + (noise(cell * 0.9) - 0.5) * 0.25);
		float ember = noise(cell * 1.1 + vec2(0.0, t * 0.15)) * noise(cell * 2.7 - vec2(t * 0.1, 0.0));
		color *= 1.0 - 0.45 * cosy * smoothstep(0.2, 1.0, away);
		color += vec3(1.0, 0.45, 0.14) * cosy * (0.02 + 0.95 * ember * ember);
		float steam = noise(vec2(cell.x * 0.45, cell.y * 0.3 + t * 0.9) + noise(cell * 0.6 + t * 0.2) * 1.4);
		color = mix(color, vec3(0.95, 0.88, 0.80), smoothstep(0.55, 0.9, steam) * (1.0 - smoothstep(0.2, 1.5, away)) * 0.34);
	}

	vec2 edge = min(UV, 1.0 - UV) * vec2(grid.x / grid.y, 1.0);
	float vignette = 0.62 + 0.38 * smoothstep(0.0, 0.22, min(edge.x, edge.y));
	// Most maps are dry: nothing of the water is worth a thought there.
	if (has_water) {
		// The shore is uneven, not a ruler line.
		vec2 bank = (vec2(noise(cell * 0.9), noise(cell * 0.9 + 37.0)) - 0.5) * 1.8;
		vec4 kinds = texture(terrain, UV + bank / grid);
		float plain = smoothstep(0.25, 0.75, kinds.g);
		float stream = smoothstep(0.25, 0.75, kinds.a);
		// Muddy water: two layers of soft noise drift down the river, thin glints ride on them
		// and the shore foams where the flood plain ends.
		vec2 flow = vec2(cell.x * 0.55, cell.y * 0.22 - t * 0.5);
		float swell = noise(flow * 1.3 + noise(flow * 0.7) * 1.6);
		float chop = noise(vec2(cell.x * 1.5, cell.y * 0.7 - t * 1.5) + swell * 1.2);
		vec3 water = water_color * (0.55 + 0.5 * swell + 0.2 * chop);
		water += vec3(0.5, 0.65, 0.7) * smoothstep(0.80, 0.97, chop) * 0.35;
		float level = max(plain * clamp(flood, 0.0, 1.0), stream);
		float foam = smoothstep(0.15, 0.45, level) * (1.0 - smoothstep(0.5, 0.95, level));
		water += vec3(0.75, 0.85, 0.85) * foam * (0.35 + 0.65 * chop) * 0.7;
		color = mix(color, water, smoothstep(0.1, 0.5, level) * (0.80 + 0.12 * swell));
	}

	color *= 1.0 - storm * 0.30;
	color += vec3(0.02, 0.05, 0.1) * storm;
	if (snow > 0.0) {
		float drift = noise(cell * 0.13 + 3.0) * 0.6 + noise(cell * 0.42) * 0.3 + noise(cell * 1.7) * 0.07 + noise(cell * 5.0) * 0.03;
		float lean = noise(cell * 0.42 + vec2(0.35, 0.45)) - noise(cell * 0.42 - vec2(0.35, 0.45));
		float cover = smoothstep(0.43, 0.485, drift) * smoothstep(3.5, 8.5, d);
		color = mix(color, vec3(0.80, 0.87, 0.97) * (0.86 - lean * 0.28 + 0.06 * noise(cell * 4.0)), cover * 0.86);
	}
	// Frost creeps in from the edges towards the nest, needles first.
	if (frost > 0.001) {
		float reach = smoothstep(4.2, 9.0, d) * (1.0 - cosy);
		float front = frost * 1.35 - (1.0 - clamp(d / 60.0, 0.0, 1.0)) * 0.35;
		float needles = 1.0 - abs(noise(cell * 1.6 + noise(cell * 3.5) * 2.0) - 0.5) * 2.0;
		needles = pow(needles, 3.0) * 0.6 + noise(cell * 5.0) * 0.4;
		float rime = smoothstep(1.0 - front, 1.35 - front, needles * 0.55 + 0.45) * reach;
		vec3 ice = vec3(0.80, 0.90, 1.0) * (0.72 + 0.35 * needles);
		color = mix(color, ice, clamp(rime, 0.0, 1.0) * 0.72);
		float glint = smoothstep(0.93, 1.0, noise(cell * 7.0 + vec2(t * 0.6, 0.0)));
		color += vec3(0.8, 0.95, 1.0) * glint * rime * 0.6;
	}
	color *= vignette;
	COLOR = vec4(color, 1.0);
}
