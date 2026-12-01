shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// A soft golden mote of dust in the sun: a round falloff with no hard edge that always faces the camera, wandering on slow
// loops on the ambient clock and glinting. Its size comes from its transform, its colour from the instance colour and its seed
// from its custom data.

global uniform float ambient_clock;
uniform float drift = 0.5;
uniform float brightness = 1.0;

varying float tw;
varying vec4 tint;

void vertex() {
	float seed = INSTANCE_CUSTOM.a * 40.0;
	vec3 base = MODEL_MATRIX[3].xyz;
	float t = ambient_clock;
	vec3 move = vec3(sin(t * 0.31 + seed) + 0.5 * sin(t * 0.77 + seed * 2.1), 0.6 * sin(t * 0.43 + seed * 1.3) - t * 0.0, cos(t * 0.37 + seed * 1.7)) * drift;
	tw = 0.2 + 0.8 * pow(0.5 + 0.5 * sin(t * (0.9 + fract(seed) * 1.3) + seed * 3.0), 2.0);
	tint = COLOR;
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
	float halo = 1.0 - smoothstep(0.55, 1.0, d);
	ALBEDO = tint.rgb * (0.1 * halo + 2.0 * core * core * core) * tw * brightness;
	ALPHA = 1.0;
}
