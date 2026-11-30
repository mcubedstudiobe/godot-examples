shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
#include "res://plush_common.gdshaderinc"
// The second pass of the translucent plush, and of its afterimages. It is the plush's own fabric at a
// fraction of its opacity, with a bright rim so the shape still reads, and a cool tint that an
// afterimage takes more of.

uniform float alpha = 0.4;
uniform float tint_amount = 0.0;
uniform vec3 tint_colour : source_color = vec3(0.55, 1.0, 0.9);
uniform vec3 rim_colour : source_color = vec3(0.7, 1.0, 0.92);

void fragment() {
	vec3 base = plush_colour(UV);
	ALBEDO = mix(base, tint_colour * 0.8, tint_amount);
	NORMAL_MAP = texture(normal_texture, UV).xyz;
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.0);
	EMISSION = rim_colour * rim * (0.5 + tint_amount * 0.6) + base * 0.25;
	ROUGHNESS = 0.6;
	ALPHA = clamp(alpha * (0.8 + rim * 0.6), 0.0, 1.0);
}
