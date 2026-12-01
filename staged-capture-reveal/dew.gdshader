shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// A bead of dew on a blade: a tiny soft glint that catches the low sun and flickers a little as the viewer's angle changes.
// It is placed once; the instance's custom data holds its own phase. Never brighter than a gentle sparkle.

varying vec4 data;

void vertex() {
	data = INSTANCE_CUSTOM;
	vec3 centre = MODEL_MATRIX[3].xyz;
	mat4 face = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], vec4(centre, 1.0));
	float size = length(MODEL_MATRIX[0].xyz);
	face[0] *= size;
	face[1] *= size;
	face[2] *= size;
	MODELVIEW_MATRIX = VIEW_MATRIX * face;
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float d = length(q);
	float core = exp(-d * d * 9.0) * smoothstep(1.0, 0.8, d);
	float flicker = 0.55 + 0.45 * sin(TIME * (0.8 + data.x * 1.6) + data.y * 40.0);
	ALBEDO = vec3(1.0, 0.95, 0.82) * core * flicker * 0.85;
	ALPHA = 1.0;
}
