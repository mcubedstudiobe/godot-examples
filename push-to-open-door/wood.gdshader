shader_type spatial;
#include "res://noise.gdshaderinc"
// Weathered painted-or-bare wood: long grain, a few knots and darker seams. `tint` is the colour of the wood or the
// paint, and `grain` how much the grain shows through.

uniform vec3 tint : source_color = vec3(0.62, 0.42, 0.24);
uniform float grain = 0.35;
uniform float plank = 0.12;
uniform float scale = 1.0;

varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	vec3 p = lpos * scale;
	float lines = vnoise(vec2(p.x * 2.0 + p.z * 3.0, (p.y + p.z * 0.3) * 38.0));
	float broad = fbm(vec2(p.x * 1.2, p.y * 9.0 + p.z * 4.0));
	float seam = smoothstep(0.012, 0.0, abs(fract((p.y + p.z * 0.0) / plank + 0.5) - 0.5) * plank);
	vec3 col = tint * (0.82 + grain * (lines * 0.6 + broad * 0.5));
	col *= 1.0 - 0.35 * seam;
	ALBEDO = col;
	ROUGHNESS = 0.78;
	SPECULAR = 0.3;
}
