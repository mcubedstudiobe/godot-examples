shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// A swing's trail: a ribbon of warm light whose strength is the vertex alpha, brightest at the club head and gone
// at the tail. It is added to the picture, so it only ever brightens what is behind it.

uniform vec3 colour : source_color = vec3(1.0, 0.78, 0.35);
uniform float peak = 1.7;

void fragment() {
	ALBEDO = colour * COLOR.a * peak;
	ALPHA = 1.0;
}
