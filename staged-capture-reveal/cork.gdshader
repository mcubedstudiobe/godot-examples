shader_type spatial;
#include "res://noise.gdshaderinc"
// A cork: warm tan with darker flecks and pale pores, from the stopper's own position so it turns with the cork.

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 p = vec2(local.x * 31.0 + local.z * 17.0, local.y * 41.0 + local.z * 23.0);
	float body = fbm(p * 0.9);
	float fleck = smoothstep(0.72, 0.8, vnoise(p * 2.3 + 4.0));
	float pore = smoothstep(0.74, 0.82, vnoise(p * 3.1 + 11.0));
	vec3 col = mix(vec3(0.74, 0.55, 0.34), vec3(0.86, 0.68, 0.44), body);
	col = mix(col, vec3(0.45, 0.29, 0.16), fleck * 0.8);
	col = mix(col, vec3(0.93, 0.8, 0.58), pore * 0.35);
	ALBEDO = col;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
