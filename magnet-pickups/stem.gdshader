shader_type spatial;
#include "res://noise.gdshaderinc"
// A pale, soft stem with fine vertical fibres. It glows faintly, and more near the cap.

uniform vec3 body : source_color = vec3(0.38, 0.3, 0.5);
uniform vec3 glow : source_color = vec3(1.0, 0.5, 0.75);

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float ang = atan(local.z, local.x);
	float fibre = 0.5 + 0.5 * sin(ang * 22.0 + local.y * 2.0 + fbm(vec2(ang * 3.0, local.y * 2.0)) * 4.0);
	ALBEDO = body * (0.7 + 0.3 * fibre);
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.0);
	EMISSION = glow * (0.1 + 0.35 * rim + 0.2 * smoothstep(0.0, 1.0, local.y / 3.0));
	ROUGHNESS = 0.6;
}
