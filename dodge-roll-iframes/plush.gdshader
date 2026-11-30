shader_type spatial;
#include "res://plush_common.gdshaderinc"
// The solid plush in the temple's light: a warm glow where the fabric catches the sun and a cool rim
// from the green shade behind it. The fabric glow is Tibo's.

uniform vec3 rim_colour : source_color = vec3(0.45, 0.85, 0.7);

void fragment() {
	ALBEDO = plush_colour(UV);
	NORMAL_MAP = texture(normal_texture, UV).xyz;
	EMISSION = mix(vec3(1.0), ALBEDO, 0.75) * clamp(smoothstep(0.6, 0.7, fresnel(1.0, NORMAL, VIEW)) * NORMAL.y, 0.0, 1.0) * 0.55;
	EMISSION += rim_colour * smoothstep(0.7, 0.97, fresnel(2.0, NORMAL, VIEW)) * 0.8;
	ROUGHNESS = 0.7;
	SPECULAR = 0.4;
}
