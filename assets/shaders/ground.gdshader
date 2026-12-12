shader_type canvas_item;
// Soil seen from above: grainy earth, rounded rocks with a soft shadow, the nest mound,
// flood plain that fills with water. terrain.r = rock, terrain.g = flood plain.

uniform sampler2D terrain : filter_linear, repeat_disable;
uniform vec2 grid = vec2(96.0, 60.0);
uniform vec2 nest = vec2(0.5, 0.5);
uniform float flood = 0.0;
uniform float storm = 0.0;
uniform float corner = 0.02;
uniform vec3 soil_dark = vec3(0.115, 0.078, 0.05);
uniform vec3 soil_light = vec3(0.235, 0.165, 0.105);
uniform vec3 rock_color = vec3(0.42, 0.36, 0.31);
uniform vec3 water_color = vec3(0.16, 0.42, 0.62);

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
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

float rock_at(vec2 uv) {
	return texture(terrain, uv).r + (fbm(uv * grid * 0.9) - 0.5) * 0.22;
}

void fragment() {
	vec2 cell = UV * grid;
	float grain = fbm(cell * 0.55);
	float fine = noise(cell * 5.0);
	vec3 color = mix(soil_dark, soil_light, grain * 0.85 + fine * 0.15);
	// Small pale specks, like sand grains.
	color += vec3(0.10, 0.08, 0.05) * step(0.965, hash(floor(cell * 6.0)));

	float plain = smoothstep(0.35, 0.65, texture(terrain, UV).g);
	vec3 bed = mix(color * 0.72, vec3(0.20, 0.19, 0.16), 0.35);
	color = mix(color, bed, plain);
	float ripple = sin(cell.x * 2.2 + TIME * 1.6 + noise(cell * 0.7) * 6.0) * 0.5 + 0.5;
	vec3 water = water_color * (0.75 + 0.35 * ripple) + vec3(0.25) * pow(ripple, 8.0);
	color = mix(color, water, plain * clamp(flood, 0.0, 1.0) * 0.92);

	float d = distance(cell, nest * grid);
	float mound = smoothstep(4.6, 2.2, d);
	color = mix(color, soil_light * 1.5, mound * 0.55);
	color = mix(color, vec3(0.03, 0.02, 0.01), smoothstep(1.7, 0.9, d));
	color += vec3(0.25, 0.18, 0.08) * smoothstep(0.35, 0.0, abs(d - 2.0)) * 0.5;

	vec2 px = 1.0 / grid;
	float shadow = smoothstep(0.42, 0.6, rock_at(UV - px * vec2(0.55, 0.75)));
	color *= 1.0 - shadow * 0.5;
	float r = rock_at(UV);
	float rock = smoothstep(0.46, 0.54, r);
	float lit = rock_at(UV + px * vec2(0.5, 0.7)) - rock_at(UV - px * vec2(0.5, 0.7));
	vec3 stone = rock_color * (0.8 + fbm(cell * 1.7) * 0.4) * (1.0 - lit * 1.6);
	stone *= 0.75 + 0.35 * smoothstep(0.5, 0.95, r);
	color = mix(color, stone, rock);

	color *= 1.0 - storm * 0.32;
	color += vec3(0.02, 0.05, 0.1) * storm;
	vec2 edge = min(UV, 1.0 - UV) * vec2(grid.x / grid.y, 1.0);
	color *= 0.72 + 0.28 * smoothstep(0.0, 0.16, min(edge.x, edge.y));
	vec2 q = (abs(UV - 0.5) * vec2(grid.x / grid.y, 1.0)) - (vec2(grid.x / grid.y, 1.0) * 0.5 - corner);
	float outside = length(max(q, 0.0)) - corner;
	COLOR = vec4(color, 1.0 - smoothstep(-0.002, 0.002, outside));
}
