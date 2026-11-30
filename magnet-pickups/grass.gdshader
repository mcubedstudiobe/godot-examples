shader_type spatial;
render_mode cull_disabled;
// A tuft of grass that sways in a slow breeze. It is dark at the root and glows at the tip.

uniform vec3 root_colour : source_color = vec3(0.02, 0.07, 0.08);
uniform vec3 tip_colour : source_color = vec3(0.35, 0.9, 0.75);

varying float tip;

void vertex() {
	tip = clamp(VERTEX.y / 0.5, 0.0, 1.0);
	vec3 world = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float sway = sin(TIME * 1.3 + world.x * 0.9 + world.z * 0.7) * 0.12 * tip * tip;
	VERTEX.x += sway;
	VERTEX.z += cos(TIME * 1.1 + world.z * 0.8) * 0.08 * tip * tip;
}

void fragment() {
	ALBEDO = mix(root_colour, tip_colour * 0.45, tip);
	EMISSION = tip_colour * pow(tip, 3.0) * 0.55;
	ROUGHNESS = 0.8;
}
