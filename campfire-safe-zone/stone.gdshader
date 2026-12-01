shader_type spatial;
#include "res://noise.gdshaderinc"
// A rounded river stone: grey, flecked, lighter where the surface faces up.

uniform vec3 base : source_color = vec3(0.3, 0.3, 0.33);
uniform float seed = 0.0;

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float patch_ = fbm(local.xz * 5.0 + local.y * 3.0 + seed);
	float fleck = vnoise(local.xy * 40.0 + local.z * 31.0 + seed);
	vec3 col = base * (0.7 + 0.5 * patch_) * (0.92 + 0.16 * fleck);
	ALBEDO = col;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}
