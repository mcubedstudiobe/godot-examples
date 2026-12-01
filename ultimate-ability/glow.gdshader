shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// A soft glowing dot that always faces the camera: a round falloff with no hard edge. Fireflies and the charge motes both
// use it. Each instance's size comes from its transform, its colour from the instance colour and its seed from its custom
// data. `drift` > 0 makes it wander on slow loops of its own, on the shader's clock (TIME is the scaled game clock, so
// the wandering slows with the world); `blink` makes it glint.

uniform float drift = 0.0;
uniform float blink = 0.0;
uniform float brightness = 1.0;
uniform vec3 base_colour : source_color = vec3(1.0);

varying float tw;
varying vec4 tint;

void vertex() {
	float seed = INSTANCE_CUSTOM.a * 40.0;
	vec3 base = MODEL_MATRIX[3].xyz;
	float t = TIME;
	vec3 move = vec3(sin(t * 0.31 + seed) + 0.5 * sin(t * 0.77 + seed * 2.1), 0.6 * sin(t * 0.43 + seed * 1.3), cos(t * 0.37 + seed * 1.7)) * drift;
	tw = mix(1.0, 0.15 + 0.85 * pow(0.5 + 0.5 * sin(t * (0.9 + fract(seed) * 1.3) + seed * 3.0), 2.0), blink);
	tint = COLOR * vec4(base_colour, 1.0);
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
	// The faint halo fades to nothing before the quad's edge, so no square shows.
	float halo = 1.0 - smoothstep(0.55, 1.0, d);
	ALBEDO = tint.rgb * (0.1 * halo + 2.2 * core * core * core) * tw * brightness;
	ALPHA = 1.0;
}
