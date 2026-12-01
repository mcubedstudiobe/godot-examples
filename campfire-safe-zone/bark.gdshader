shader_type spatial;
#include "res://noise.gdshaderinc"
// Bark for the trunks and the log: ridges that run along the wood, some moss on the upper side and, for the burning logs, a charred
// surface with embers glowing in its cracks.

uniform vec3 wood : source_color = vec3(0.17, 0.11, 0.07);
uniform float ridges = 14.0;
uniform float moss_amount = 0.0;
uniform float char_amount = 0.0;
uniform float glow = 0.0;
uniform vec3 glow_colour : source_color = vec3(1.0, 0.4, 0.08);

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float around = UV.x * ridges;
	float along = UV.y * 3.0;
	float ridge = vnoise(vec2(around, along * 0.5));
	float crack = smoothstep(0.42, 0.5, vnoise(vec2(around * 0.7 + 3.0, along * 2.4)));
	vec3 col = wood * (0.6 + 0.8 * ridge);
	col = mix(col, vec3(0.025, 0.02, 0.018), char_amount * (0.6 + 0.4 * ridge));
	col = mix(col, vec3(0.05, 0.1, 0.05), moss_amount * smoothstep(0.45, 0.8, fbm(local.xz * 4.0 + local.y * 3.0)));
	ALBEDO = col;
	ROUGHNESS = 0.92;
	EMISSION = glow_colour * glow * crack * char_amount * (0.4 + 0.8 * vnoise(vec2(around * 2.0, along * 3.0)));
}
