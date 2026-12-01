shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// Dust motes drifting in the light: each billboard is placed once, then drifts on slow loops of its own
// and glints. Its size comes from its transform and its seed from the instance's custom data.

uniform float drift = 0.35;

varying float glint;

void vertex() {
	float seed = INSTANCE_CUSTOM.a * 40.0;
	vec3 base = MODEL_MATRIX[3].xyz;
	float t = TIME;
	vec3 move = vec3(sin(t * 0.21 + seed) + 0.5 * sin(t * 0.63 + seed * 2.1), 0.5 * sin(t * 0.33 + seed * 1.3) - t * 0.0, cos(t * 0.27 + seed * 1.7)) * drift;
	move.y += mod(t * 0.05 + seed, 1.0) * 0.8 - 0.4;
	glint = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(t * (1.0 + fract(seed) * 1.5) + seed * 3.0), 2.0);
	mat4 face = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], vec4(base + move, 1.0));
	float size = length(MODEL_MATRIX[0].xyz);
	face[0] *= size;
	face[1] *= size;
	face[2] *= size;
	MODELVIEW_MATRIX = VIEW_MATRIX * face;
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float core = smoothstep(1.0, 0.0, d);
	ALBEDO = vec3(1.0, 0.9, 0.65) * (0.2 + 1.8 * core * core * core) * glint;
	ALPHA = 1.0;
}
