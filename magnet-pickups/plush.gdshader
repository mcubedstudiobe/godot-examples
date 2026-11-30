shader_type spatial;
#include "res://plush_common.gdshaderinc"
// The solid plush at dusk: a warm glow where the fabric catches the light, a cool rim from the
// blue shade behind it, and gold pupils when it is greedy. The fabric glow is Tibo's.

uniform vec3 rim_colour : source_color = vec3(0.35, 0.55, 1.0);

void fragment() {
	ALBEDO = plush_colour(UV);
	NORMAL_MAP = texture(normal_texture, UV).xyz;
	EMISSION = mix(vec3(1.0), ALBEDO, 0.75) * clamp(smoothstep(0.6, 0.7, fresnel(1.0, NORMAL, VIEW)) * NORMAL.y, 0.0, 1.0) * 0.55;
	EMISSION += rim_colour * smoothstep(0.7, 0.97, fresnel(2.0, NORMAL, VIEW)) * 0.8;
	float gold = pupil(UV) * greed;
	ALBEDO = mix(ALBEDO, GOLD, gold);
	EMISSION += GOLD * gold * 0.9;
	ROUGHNESS = 0.7;
	SPECULAR = 0.4;
}
