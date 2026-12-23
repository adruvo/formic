shader_type canvas_item;
// Small life in the air above the map: motes, fireflies, snow, spores, dust or leaves. Every
// instance floats by itself. INSTANCE_CUSTOM: four random numbers.

uniform int kind = 0;
uniform vec2 grid = vec2(96.0, 60.0);
uniform vec4 tint : source_color = vec4(1.0, 0.9, 0.7, 0.5);
uniform float still = 0.0;
// Seconds of storm so far. The wind adds to the way of a flake, it is no factor of the time:
// that made every flake race over the map while a storm came or went.
uniform float gust = 0.0;

varying vec4 rnd;
varying float glow;

void vertex() {
	rnd = INSTANCE_CUSTOM;
	float t = TIME * (1.0 - still) + rnd.w * 60.0;
	vec2 speed = vec2(0.5, -0.25);
	vec2 wind = vec2(0.0);
	float size = 0.35;
	float sway = 1.2;
	if (kind == 1) {
		speed = vec2(0.35, -0.12);
		size = 0.55;
		sway = 3.0;
	} else if (kind == 2) {
		speed = vec2(1.1, 2.4);
		wind = vec2(7.0, 3.0) * gust;
		size = 0.26;
		sway = 1.0;
	} else if (kind == 3) {
		speed = vec2(0.2, -0.6);
		size = 0.4;
		sway = 1.6;
	} else if (kind == 4) {
		speed = vec2(3.2, 0.3);
		size = 0.3;
		sway = 0.6;
	} else if (kind == 5) {
		speed = vec2(1.4, 0.9);
		size = 1.15;
		sway = 2.6;
	}
	vec2 at = rnd.xy * (grid + 8.0) + (speed * t + wind) * (0.5 + rnd.z);
	at += vec2(sin(t * 0.7 + rnd.x * 40.0), cos(t * 0.53 + rnd.y * 40.0)) * sway;
	at = mod(at, grid + 8.0) - 4.0;
	float turn = kind == 5 ? t * (0.6 + rnd.z) : 0.0;
	vec2 corner = VERTEX * size * (0.6 + 0.8 * rnd.z);
	if (kind == 5) {
		corner.y *= 0.35 + 0.65 * abs(sin(t * 1.1 + rnd.z * 9.0));
	}
	corner = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * corner;
	VERTEX = at + corner;
	float beat = sin(t * (0.9 + rnd.z) + rnd.x * 50.0);
	glow = kind == 1 ? smoothstep(0.1, 0.9, beat) : 0.65 + 0.35 * beat;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p);
	vec4 color = tint;
	float alpha;
	if (kind == 5) {
		float leaf = length(vec2(p.x, p.y / (0.52 * (1.0 - 0.45 * p.x * p.x))));
		alpha = 1.0 - smoothstep(0.86, 0.98, leaf);
		color.rgb *= 0.75 + 0.35 * step(0.0, p.y) + 0.4 * (1.0 - smoothstep(0.02, 0.08, abs(p.y)));
		color.rgb = mix(color.rgb, color.rgb * vec3(1.2, 0.7, 0.5), rnd.z);
	} else if (kind == 1) {
		alpha = (1.0 - smoothstep(0.08, 0.22, d)) + (1.0 - smoothstep(0.0, 1.0, d)) * 0.4;
	} else {
		alpha = 1.0 - smoothstep(0.1, 1.0, d);
		alpha *= alpha;
	}
	COLOR = vec4(color.rgb, clamp(alpha, 0.0, 1.0) * color.a * glow);
}
