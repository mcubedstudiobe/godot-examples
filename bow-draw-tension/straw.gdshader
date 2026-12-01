shader_type spatial;
#include "res://noise.gdshaderinc"
// A hay bale: packed straw lying along the bale's length, golden with a few darker pressed strands, and two strings
// binding it. Everything comes from the bale's own space, so the straw stays on the bale however it is placed.

uniform vec3 straw : source_color = vec3(0.86, 0.66, 0.26);
uniform vec3 straw_dark : source_color = vec3(0.55, 0.38, 0.13);
uniform vec3 string_colour : source_color = vec3(0.34, 0.22, 0.1);

varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	// The straw runs along the bale's z axis (the long side), so the noise is stretched along it.
	vec2 q = vec2(lpos.x * 70.0 + lpos.y * 41.0, lpos.z * 5.0 + lpos.y * 3.0);
	float strands = vnoise(q);
	float fine = vnoise(vec2(lpos.x * 190.0 + lpos.y * 120.0, lpos.z * 14.0));
	float tone = fbm(vec2(lpos.x * 3.0 + lpos.y * 2.0, lpos.z * 2.0));
	vec3 col = mix(straw_dark, straw, clamp(0.35 + strands * 0.5 + tone * 0.4, 0.0, 1.0));
	col *= 0.86 + 0.28 * fine;
	// Two strings round the bale, a third of the way in from each end.
	float bind = smoothstep(0.018, 0.01, abs(abs(lpos.z) - 0.27));
	col = mix(col, string_colour, bind * 0.9);
	ALBEDO = col;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
