shader_type spatial;
#include "res://plush_common.gdshaderinc"
// The plush by the table lamp: the fabric glows where it catches the light, a cool rim from the window behind it
// and a warm one from the lamp. The fabric glow is Tibo's.

uniform vec3 rim_colour : source_color = vec3(0.5, 0.65, 1.0);

void fragment() {
	vec3 body = plush_colour(UV);
	ALBEDO = body;
	NORMAL_MAP = texture(normal_texture, UV).xyz;
	EMISSION = mix(vec3(1.0), ALBEDO, 0.75) * clamp(smoothstep(0.6, 0.7, fresnel(1.0, NORMAL, VIEW)) * NORMAL.y, 0.0, 1.0) * 0.5;
	EMISSION += rim_colour * smoothstep(0.7, 0.97, fresnel(2.0, NORMAL, VIEW)) * 0.7;
	ROUGHNESS = 0.8;
	SPECULAR = 0.4;
}
