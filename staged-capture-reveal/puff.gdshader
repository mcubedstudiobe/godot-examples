shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A soft billboard puff of dust: a round blob with no edge, lit by nothing. Its colour comes from the instance, its
// opacity from `alpha`, and the falloff is a smooth ball so no quad is ever seen.

uniform vec3 tint : source_color = vec3(0.92, 0.94, 0.98);
uniform float alpha = 1.0;

void vertex() {
	mat4 face = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	face[0] *= length(MODEL_MATRIX[0].xyz);
	face[1] *= length(MODEL_MATRIX[1].xyz);
	face[2] *= length(MODEL_MATRIX[2].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * face;
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float ball = smoothstep(1.0, 0.0, d);
	ALBEDO = tint * (0.8 + 0.3 * ball);
	ALPHA = ball * ball * alpha;
}
