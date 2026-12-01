shader_type spatial;
#include "res://noise.gdshaderinc"
// A chunk of the forge floor: dark basalt with a few hot cracks that still glow from the lava under it. It is lit by the
// scene like any rock; the cracks are the only part that shines.

varying vec3 wpos;
varying vec3 local;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local = VERTEX;
}

void fragment() {
	float grain = fbm(local.xz * 14.0 + local.y * 9.0);
	vec3 rock = mix(vec3(0.07, 0.065, 0.07), vec3(0.2, 0.17, 0.16), grain);
	float crack = smoothstep(0.03, 0.0, abs(fbm(local.xy * 22.0 + 3.1) - 0.5)) * 0.8;
	ALBEDO = rock;
	EMISSION = vec3(1.0, 0.38, 0.08) * crack * 1.6;
	ROUGHNESS = 0.9;
}
