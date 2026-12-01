shader_type spatial;
render_mode cull_back;
#include "res://noise.gdshaderinc"
// Weathered deck boards laid across a pier: each board has its own tone and a dark gap to the next. Works from the mesh's own
// coordinates: boards are `board` metres wide along the local Z axis.

uniform vec3 tint : source_color = vec3(0.66, 0.46, 0.27);
uniform float board = 0.34;

varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	float id = floor(lpos.z / board);
	float f = fract(lpos.z / board);
	float tone = hash21(vec2(id, 7.0));
	float seam = smoothstep(0.0, 0.07, f) * smoothstep(1.0, 0.93, f);
	float streak = vnoise(vec2(lpos.x * 6.0, lpos.z * 1.5 + id));
	vec3 col = tint * (0.8 + 0.3 * tone) * (0.92 + 0.16 * streak);
	col *= 0.5 + 0.5 * seam;
	ALBEDO = col;
	ROUGHNESS = 0.8;
	SPECULAR = 0.25;
}
