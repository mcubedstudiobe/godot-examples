shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
// One spark of the trail: a soft four-pointed glint that shrinks and fades as it ages. Billboarded, so it always faces
// the camera. `age` runs 0 to 1 over the spark's life.

instance uniform float age = 0.0;
uniform vec3 tint : source_color = vec3(1.0, 0.82, 0.4);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(1.0, 0.0, 0.0, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), MODEL_MATRIX[3]);
	float k = 1.0 - age * 0.6;
	VERTEX *= k;
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float core = smoothstep(0.55, 0.0, length(q));
	float cross_h = smoothstep(0.14, 0.0, abs(q.y)) * smoothstep(1.0, 0.0, abs(q.x));
	float cross_v = smoothstep(0.14, 0.0, abs(q.x)) * smoothstep(1.0, 0.0, abs(q.y));
	float glint = core * 0.8 + (cross_h + cross_v) * 0.55;
	float life = (1.0 - age) * smoothstep(0.0, 0.05, age + 0.05);
	ALBEDO = tint * glint * life * 1.1;
	ALPHA = 1.0;
}
