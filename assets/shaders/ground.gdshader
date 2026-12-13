shader_type canvas_item;
// Shows the baked ground and adds what moves: light through the canopy, the flood, the
// storm. terrain.g = flood plain.

uniform sampler2D baked : filter_linear, repeat_disable;
uniform sampler2D terrain : filter_linear, repeat_disable;
uniform vec2 grid = vec2(96.0, 60.0);
uniform vec2 nest = vec2(0.5, 0.5);
uniform float flood = 0.0;
uniform float storm = 0.0;
uniform float still = 0.0;
// 0..1: how busy the nest entrance is.
uniform float bustle = 0.0;
uniform vec3 light : source_color = vec3(1.0, 0.85, 0.63);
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

void fragment() {
	vec2 cell = UV * grid;
	float t = TIME * (1.0 - still);
	vec3 color = texture(baked, UV).rgb;

	// Pools of soft light that drift a little, as if leaves moved far above.
	vec2 sway = vec2(sin(t * 0.21), cos(t * 0.17)) * 0.9;
	float canopy = noise(cell * 0.075 + sway * 0.12) * 0.65 + noise(cell * 0.19 - sway * 0.2) * 0.35;
	float glow = smoothstep(0.42, 0.72, canopy) * (1.0 - storm * 0.9);
	color *= mix(vec3(0.80, 0.82, 0.90), vec3(0.82) + light * 0.5, glow);

	// The nest breathes warm light when many ants carry food in.
	float d = distance(cell, nest * grid);
	color += light * vec3(0.9, 0.6, 0.3) * exp(-d * d * 0.045) * (0.10 + 0.28 * bustle);

	// The shore is uneven, not a ruler line.
	vec2 bank = (vec2(noise(cell * 0.9), noise(cell * 0.9 + 37.0)) - 0.5) * 1.8;
	float plain = smoothstep(0.25, 0.75, texture(terrain, UV + bank / grid).g);
	// Muddy water: two layers of soft noise drift down the river, thin glints ride on them
	// and the shore foams where the flood plain ends.
	vec2 flow = vec2(cell.x * 0.55, cell.y * 0.22 - t * 0.5);
	float swell = noise(flow * 1.3 + noise(flow * 0.7) * 1.6);
	float chop = noise(vec2(cell.x * 1.5, cell.y * 0.7 - t * 1.5) + swell * 1.2);
	vec3 water = water_color * (0.55 + 0.5 * swell + 0.2 * chop);
	water += vec3(0.5, 0.65, 0.7) * smoothstep(0.80, 0.97, chop) * 0.35;
	float level = plain * clamp(flood, 0.0, 1.0);
	float foam = smoothstep(0.15, 0.45, level) * (1.0 - smoothstep(0.5, 0.95, level));
	water += vec3(0.75, 0.85, 0.85) * foam * (0.35 + 0.65 * chop) * 0.7;
	color = mix(color, water, smoothstep(0.1, 0.5, level) * (0.80 + 0.12 * swell));

	color *= 1.0 - storm * 0.30;
	color += vec3(0.02, 0.05, 0.1) * storm;
	vec2 edge = min(UV, 1.0 - UV) * vec2(grid.x / grid.y, 1.0);
	color *= 0.62 + 0.38 * smoothstep(0.0, 0.22, min(edge.x, edge.y));
	COLOR = vec4(color, 1.0);
}
