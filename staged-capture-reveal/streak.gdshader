shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, blend_mix;
// One raindrop: a soft, thin streak that stays upright and turns to face the camera. Its length is the instance's own height
// and its width the instance's own width, so a drizzle is a field of these.

uniform vec3 colour : source_color = vec3(0.42, 0.62, 0.86);
uniform float strength = 0.95;

void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	vec3 up = MODEL_MATRIX[1].xyz;
	vec3 to_camera = normalize(INV_VIEW_MATRIX[3].xyz - centre);
	vec3 side = normalize(cross(normalize(up), to_camera)) * length(MODEL_MATRIX[0].xyz);
	mat4 face = mat4(vec4(side, 0.0), vec4(up, 0.0), vec4(cross(normalize(side), normalize(up)), 0.0), vec4(centre, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * face;
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float body = smoothstep(1.0, 0.15, length(vec2(q.x, q.y * 0.82)));
	float tail = smoothstep(-1.0, 0.4, -q.y);
	ALBEDO = colour;
	ALPHA = body * (0.35 + 0.65 * tail) * strength;
}
