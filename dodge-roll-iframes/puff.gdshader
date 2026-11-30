shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// A puff of dust: a soft round blob that always faces the camera. Each instance's colour carries its
// tint and its opacity, and its transform carries its position and size.

varying vec4 data;

void vertex() {
	data = COLOR;
	mat4 face = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	float size = length(MODEL_MATRIX[0].xyz);
	face[0] *= size;
	face[1] *= size;
	face[2] *= size;
	MODELVIEW_MATRIX = VIEW_MATRIX * face;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float soft = smoothstep(1.0, 0.25, d);
	ALBEDO = data.rgb * (0.85 + 0.15 * smoothstep(0.2, 0.9, d));
	ALPHA = soft * soft * data.a;
}
