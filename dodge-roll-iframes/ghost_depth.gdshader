shader_type spatial;
render_mode unshaded, depth_draw_always, cull_back, blend_mix, shadows_disabled;
// The first of the translucent plush's two passes. It paints nothing, but it writes the depth of the
// surface nearest the camera, so the second pass colours only that surface. Without it, the arm
// behind the body and the back of the head would show through the front of the fabric.

void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
