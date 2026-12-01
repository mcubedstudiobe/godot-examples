shader_type spatial;
render_mode cull_disabled;
// A flower's stem: a thin green ribbon that sways with the grass.
varying float along;
void vertex() {
	along = clamp(VERTEX.y / 0.25, 0.0, 1.0);
	vec3 base = MODEL_MATRIX[3].xyz;
	VERTEX.x += sin(TIME * 1.2 + base.x * 1.7 + base.z * 1.3) * 0.02 * along * along;
}
void fragment() {
	ALBEDO = mix(vec3(0.1, 0.3, 0.1), vec3(0.28, 0.5, 0.18), along);
	ROUGHNESS = 0.7;
}
