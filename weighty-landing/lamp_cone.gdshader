shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
// The cone of light under the lamp shade, drawn on a flat quad behind everything the plush touches,
// so it never washes over the plush itself. Brightest at the shade, fading down and to the edges.
uniform vec3 tint : source_color = vec3(1.0, 0.72, 0.4);
uniform float strength = 0.45;
uniform float top_half_width = 0.8;
uniform float bottom_half_width = 2.6;

void fragment() {
	float along = 1.0 - UV.y; // 1 at the shade, 0 at the desk
	float half_width = mix(bottom_half_width, top_half_width, along);
	float across = abs(UV.x - 0.5) * 6.0; // metres from the middle (the quad is 6 m wide)
	float edge = smoothstep(half_width, half_width * 0.35, across);
	ALBEDO = tint * strength * pow(along, 1.3) * edge;
	ALPHA = 1.0;
}
