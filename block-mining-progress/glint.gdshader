shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// A four-point sparkle on a billboard: a soft round core and two thin rays, lit by nothing. `strength` fades it in and out.

uniform vec3 tint : source_color = vec3(1.0, 0.86, 0.5);
uniform float strength = 1.0;

void vertex() {
	mat4 face = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	face[0] *= length(MODEL_MATRIX[0].xyz);
	face[1] *= length(MODEL_MATRIX[1].xyz);
	face[2] *= length(MODEL_MATRIX[2].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * face;
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float d = length(q);
	float core = pow(smoothstep(0.55, 0.0, d), 2.0);
	float ray_x = smoothstep(0.07, 0.0, abs(q.y)) * smoothstep(1.0, 0.0, abs(q.x));
	float ray_y = smoothstep(0.07, 0.0, abs(q.x)) * smoothstep(1.0, 0.0, abs(q.y));
	ALBEDO = tint * (core * 0.25 + (ray_x + ray_y) * 0.3) * strength;
	ALPHA = 1.0;
}
