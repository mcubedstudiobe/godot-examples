shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// A blade of meadow grass: a tapered strip that is dark at the root and bright, a little yellow, at the tip. The wind moves the
// tip a few centimetres on a slow wave that crosses the field. Each instance's colour (from the multimesh) tints it, and the
// light coming through from behind warms the tip.

uniform float wind = 1.0;

varying float along;
varying vec3 tone;

void vertex() {
	along = clamp(VERTEX.y / 0.25, 0.0, 1.0);
	vec3 base = MODEL_MATRIX[3].xyz;
	float wave = sin(TIME * 1.35 + base.x * 1.7 + base.z * 1.3) + 0.5 * sin(TIME * 2.3 + base.x * 3.1 - base.z * 2.1);
	float lean = wave * 0.035 * wind * along * along;
	VERTEX.x += lean / max(length(MODEL_MATRIX[0].xyz), 0.01) * 1.0;
	VERTEX.z += lean * 0.4;
	tone = INSTANCE_CUSTOM.rgb;
}

void fragment() {
	vec3 root = tone * vec3(0.16, 0.36, 0.12);
	vec3 tip = tone * vec3(0.62, 0.92, 0.3);
	ALBEDO = mix(root, tip, pow(max(along, 0.001), 1.4));
	ROUGHNESS = 0.7;
	SPECULAR = 0.05;
	BACKLIGHT = vec3(0.12, 0.2, 0.05) * along;
}
