shader_type spatial;
render_mode cull_disabled;
// Beach grass tufts: blades that run dark green at the root to gold at the tip (the mesh's vertex colour holds the blend)
// and sway together in the wind, more toward the tips. Each instance's colour tints it a little.

uniform float sway = 0.06;

void vertex() {
	float tip = COLOR.a;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * 1.6 + w.x * 0.35 + w.z * 0.27;
	VERTEX.x += sin(t) * sway * tip * tip;
	VERTEX.z += cos(t * 0.8) * sway * 0.6 * tip * tip;
}

void fragment() {
	vec3 root = vec3(0.17, 0.36, 0.10);
	vec3 top = vec3(0.86, 0.80, 0.34);
	ALBEDO = mix(root, top, COLOR.a) * (0.9 + 0.2 * COLOR.r);
	ROUGHNESS = 0.7;
	SPECULAR = 0.2;
	BACKLIGHT = vec3(0.12, 0.14, 0.04);
}
