shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// A leaf drifting down: each quad falls along its own loop, sways, and tumbles. Its place is a function of the ambient clock
// (a global the scenery advances by real seconds) and its instance seed, so the drift is the same every run and keeps going
// while the game is held for a few frames. The quad is cut into a leaf shape in the fragment shader, so it has no hard edge.

global uniform float ambient_clock;
uniform float fall_speed = 0.32;
uniform float height = 6.0;
uniform float sway = 0.9;

varying vec4 tint;
varying vec2 leaf_uv;

mat3 turn(vec3 axis, float angle) {
	axis = normalize(axis);
	float s = sin(angle);
	float c = cos(angle);
	float t = 1.0 - c;
	return mat3(
		vec3(t * axis.x * axis.x + c, t * axis.x * axis.y + s * axis.z, t * axis.x * axis.z - s * axis.y),
		vec3(t * axis.x * axis.y - s * axis.z, t * axis.y * axis.y + c, t * axis.y * axis.z + s * axis.x),
		vec3(t * axis.x * axis.z + s * axis.y, t * axis.y * axis.z - s * axis.x, t * axis.z * axis.z + c));
}

void vertex() {
	float seed = INSTANCE_CUSTOM.a * 100.0;
	vec3 base = MODEL_MATRIX[3].xyz;
	float cycle = fract(ambient_clock * fall_speed * (0.7 + fract(seed * 1.7) * 0.6) / height * 3.0 + fract(seed));
	vec3 at = base;
	at.y = base.y + height * (0.5 - cycle);
	at.x += sin(ambient_clock * 0.6 + seed) * sway + sin(ambient_clock * 1.3 + seed * 2.0) * sway * 0.3;
	at.z += cos(ambient_clock * 0.5 + seed * 1.4) * sway * 0.5;
	float size = length(MODEL_MATRIX[0].xyz);
	// A leaf grows in at the top of its fall and shrinks away at the bottom, so it never pops in or out.
	float grow = smoothstep(0.0, 0.06, cycle) * (1.0 - smoothstep(0.86, 1.0, cycle));
	vec3 axis = vec3(sin(seed), 1.0, cos(seed * 1.3));
	mat3 spin = turn(axis, ambient_clock * (0.8 + fract(seed * 3.1)) + seed) * turn(vec3(1.0, 0.0, 0.2), sin(ambient_clock * 1.1 + seed) * 0.9);
	VERTEX = spin * (VERTEX * grow) + (at - base) / size;
	NORMAL = spin * vec3(0.0, 0.0, 1.0);
	tint = COLOR;
	leaf_uv = UV;
}

void fragment() {
	vec2 q = leaf_uv * 2.0 - 1.0;
	float shape = (1.0 - abs(q.x) * 1.9 / (1.0 - 0.35 * abs(q.y))) * (1.0 - q.y * q.y);
	float vein = smoothstep(0.1, 0.0, abs(q.x));
	ALBEDO = tint.rgb * (0.85 + 0.35 * vein);
	ALPHA = smoothstep(0.0, 0.18, shape);
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ROUGHNESS = 0.7;
	BACKLIGHT = tint.rgb * 0.6;
	EMISSION = tint.rgb * 0.18;
}
