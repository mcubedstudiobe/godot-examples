shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, fog_disabled;
// Fireflies and drifting spores: each billboard is placed once and then wanders on slow loops
// of its own, rises, and blinks. Colour and size come from the instance's custom data.

uniform float rise = 0.12;
uniform float wander = 0.6;

varying vec4 data;

void vertex() {
	data = INSTANCE_CUSTOM;
	float seed = data.a * 40.0;
	vec3 base = MODEL_MATRIX[3].xyz;
	float t = TIME;
	vec3 move = vec3(sin(t * 0.37 + seed) + 0.5 * sin(t * 0.91 + seed * 2.1), 0.4 * sin(t * 0.53 + seed * 1.3), cos(t * 0.31 + seed * 1.7) + 0.5 * cos(t * 0.83 + seed * 0.6)) * wander;
	move.y += mod(t * rise + seed, 3.0) - 1.5;
	vec3 centre = base + move;
	float blink = 0.55 + 0.45 * sin(t * (1.2 + fract(seed) * 2.0) + seed * 3.0);
	data.a = blink;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], vec4(centre, 1.0));
	VERTEX *= length(MODEL_MATRIX[0].xyz);
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float core = smoothstep(1.0, 0.0, d);
	ALBEDO = data.rgb * (0.4 + 2.2 * core * core);
	ALPHA = core * core * data.a;
}
