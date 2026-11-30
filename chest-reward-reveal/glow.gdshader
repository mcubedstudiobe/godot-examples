shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, fog_disabled;
// A round soft glow that always faces the camera: dust motes, the halo round the sword and the
// glare at the lid. `alpha` is a per-instance brightness so every mote can fade on its own.

uniform vec4 tint : source_color = vec4(1.0, 0.9, 0.6, 1.0);
uniform float power = 2.0;
instance uniform float alpha = 1.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
			vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
			vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
			vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float a = pow(clamp(1.0 - r, 0.0, 1.0), power);
	ALBEDO = tint.rgb * a * alpha;
	ALPHA = 1.0;
}
