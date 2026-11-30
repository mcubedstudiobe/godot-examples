shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, fog_disabled;
// A soft spark left behind a flying pickup. Its `life` runs from 1 down to 0.

instance uniform float life = 0.0;
uniform vec3 tint : source_color = vec3(1.0, 0.78, 0.3);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX *= 0.15 + 0.85 * life;
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	ALBEDO = tint;
	ALPHA = smoothstep(1.0, 0.0, d) * life * life;
}
