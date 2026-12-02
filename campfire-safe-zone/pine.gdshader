shader_type spatial;
#include "res://noise.gdshaderinc"
// Pine needles in the dark: deep blue-green with clumps of lighter and darker needles, worked out in the tree's own space so every
// tree carries it with it, and a slightly lighter tip on each tier.

uniform vec3 deep : source_color = vec3(0.05, 0.13, 0.11);
uniform vec3 tip : source_color = vec3(0.12, 0.25, 0.19);

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float clump = fbm(vec2(atan(local.z, local.x) * 3.0, local.y * 1.7));
	float needles = vnoise(vec2(atan(local.z, local.x) * 14.0, local.y * 9.0));
	vec3 col = mix(deep, tip, clump * 0.8 + needles * 0.25);
	ALBEDO = col;
	ROUGHNESS = 0.92;
	SPECULAR = 0.1;
}
