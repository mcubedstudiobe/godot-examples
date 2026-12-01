shader_type spatial;
#include "res://noise.gdshaderinc"
// Glossy painted planks: a clean, saturated colour with faint grain showing through, dark seams between the boards and a
// soft sheen, so a cart reads as one clear colour at phone size. `tint` is the paint.

uniform vec3 tint : source_color = vec3(0.9, 0.2, 0.2);
uniform float grain = 0.12;
uniform float plank = 0.16;

varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	vec3 p = lpos;
	float lines = vnoise(vec2(p.x * 2.0 + p.z * 3.0, (p.y + p.z * 0.3) * 40.0));
	float seam = smoothstep(0.012, 0.0, abs(fract(p.y / plank + 0.5) - 0.5) * plank);
	vec3 col = tint * (1.0 - grain * 0.5 + grain * lines);
	col *= 1.0 - 0.28 * seam;
	ALBEDO = col;
	ROUGHNESS = 0.4;
	SPECULAR = 0.55;
	RIM = 0.25;
	RIM_TINT = 0.6;
}
