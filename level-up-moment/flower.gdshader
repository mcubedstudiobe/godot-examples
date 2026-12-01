shader_type spatial;
render_mode cull_disabled;
// A sunflower head on a flat disc: a dark seeded middle with a spiral of seeds, and a ring of long yellow petals.

uniform vec3 petal : source_color = vec3(1.0, 0.78, 0.1);
uniform vec3 seeds : source_color = vec3(0.24, 0.13, 0.06);

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float a = atan(q.y, q.x);
	float petals = 0.5 + 0.5 * cos(a * 14.0);
	float edge = 0.98 - 0.22 * (1.0 - petals * petals);
	if (r > edge) {
		discard;
	}
	vec3 col = mix(petal * 0.85, petal * 1.1, smoothstep(0.3, 0.95, r));
	float spiral = 0.5 + 0.5 * sin(a * 21.0 + r * 40.0);
	vec3 middle = seeds * (0.7 + 0.6 * spiral) + vec3(0.12, 0.07, 0.0) * smoothstep(0.38, 0.0, r);
	col = mix(col, middle, smoothstep(0.42, 0.36, r));
	ALBEDO = col;
	ROUGHNESS = 0.7;
}
