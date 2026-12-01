shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
// Dust motes drifting in a beam of moonlight. Each quad is one mote: it floats on its own slow loops (the shader's own clock,
// so it keeps moving whenever the game is held), turns to face the camera and shows only while it is inside the beam.

uniform vec3 beam_from = vec3(0.0);
uniform vec3 beam_dir = vec3(0.0, 0.0, 1.0);
uniform float beam_radius = 0.5;
uniform float beam_spread = 0.2;
uniform vec3 colour : source_color = vec3(0.62, 0.74, 1.0);
uniform float strength = 0.7;
uniform float size = 0.009;

varying float vis;

void vertex() {
	vec3 seed = INSTANCE_CUSTOM.xyz;
	vec3 base = MODEL_MATRIX[3].xyz;
	float t = TIME;
	vec3 drift = vec3(sin(t * 0.21 + seed.x * 40.0) * 0.26, sin(t * 0.13 + seed.y * 30.0) * 0.2 - t * 0.012, cos(t * 0.17 + seed.z * 50.0) * 0.26);
	vec3 world = base + drift;
	vec3 d = world - beam_from;
	float run = dot(d, beam_dir);
	float reach = length(d - beam_dir * run);
	float radius = beam_radius + run * beam_spread;
	float near = smoothstep(1.0, 2.4, distance(world, CAMERA_POSITION_WORLD));
	float twinkle = 0.55 + 0.45 * sin(t * (1.1 + seed.y * 2.2) + seed.z * 31.0);
	vis = smoothstep(radius, radius * 0.25, reach) * step(0.0, run) * twinkle * near;
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 up = normalize(INV_VIEW_MATRIX[1].xyz);
	world += (right * VERTEX.x + up * VERTEX.y) * size * (0.6 + seed.x);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	float disc = smoothstep(0.5, 0.15, length(UV - vec2(0.5)));
	ALBEDO = colour * strength;
	ALPHA = vis * disc;
}
