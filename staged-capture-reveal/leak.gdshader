shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// The pale light that seeps round the cork while the cloud pushes at it. `glow` runs 0 to 1; the ring is soft at both edges
// and never brighter than a gentle glow.
uniform vec3 colour : source_color = vec3(0.7, 0.88, 1.0);
uniform float glow = 0.0;

void fragment() {
	float across = abs(UV.y - 0.5) * 2.0;
	float soft = smoothstep(1.0, 0.0, across);
	ALBEDO = colour * soft * soft * glow * 0.9;
	ALPHA = 1.0;
}
