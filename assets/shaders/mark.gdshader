shader_type canvas_item;
// Small marks that come and go by themselves: a ring that grows, with the crumb that rises
// from the nest, or a stain where an ant died. The mesh is sent once per mark, never per
// frame. INSTANCE_CUSTOM: birth, first radius, last radius (cells), style.

uniform float now = 0.0;
uniform float life = 0.6;
uniform float reach = 5.6;
// Cells per pixel.
uniform float px = 0.05;

varying vec4 mark;
varying float age;
varying vec4 tone;

void vertex() {
	mark = INSTANCE_CUSTOM;
	age = (now - mark.x) / life;
	tone = COLOR;
	if (age < 0.0 || age >= 1.0) {
		VERTEX = vec2(0.0);
	}
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * reach;
	float fade = 1.0 - age;
	float radius = mix(mark.y, mark.z, age);
	float d = length(p);
	float shape = 1.0 - smoothstep(px, px * 2.4, abs(d - radius));
	shape *= 0.7;
	if (mark.w > 1.5) {
		shape = 1.0 - smoothstep(radius - px * 1.5, radius, d);
	} else if (mark.w > 0.5) {
		float crumb = length(p - vec2(0.0, -age * 2.2));
		shape = max(shape, 1.0 - smoothstep(0.34 - px * 1.5, 0.34, crumb));
	}
	COLOR = vec4(tone.rgb, tone.a * shape * fade);
}
