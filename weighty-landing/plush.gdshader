shader_type spatial;
#include "res://plush_common.gdshaderinc"
// The solid plush. The glow on the edge of the fabric is Tibo's.

void fragment() {
	ALBEDO = plush_colour(UV);
	NORMAL_MAP = texture(normal_texture, UV).xyz;
	EMISSION = mix(vec3(1.0), ALBEDO, 0.75) * clamp(smoothstep(0.6, 0.7, fresnel(1.0, NORMAL, VIEW)) * NORMAL.y, 0.0, 1.0) * 0.35;
	// A cool moonlight rim, so the edge always separates from the wall.
	EMISSION += vec3(0.25, 0.5, 1.0) * smoothstep(0.78, 0.97, fresnel(2.0, NORMAL, VIEW)) * (0.5 - 0.5 * NORMAL.x) * 0.9;
	EMISSION = mix(EMISSION, vec3(3.0), flash);
	ALBEDO = mix(ALBEDO, vec3(0.0), flash);
	ROUGHNESS = 0.7;
	SPECULAR = 0.2;
}
