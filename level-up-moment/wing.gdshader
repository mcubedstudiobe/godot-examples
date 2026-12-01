shader_type spatial;
render_mode cull_disabled, unshaded;
// One butterfly wing: a rounded fan with a dark rim, a lighter spot and the colour of its butterfly.

uniform vec3 colour : source_color = vec3(1.0, 0.7, 0.15);

void fragment() {
	vec2 q = UV * 2.0 - vec2(1.0, 1.0);
	float r = length(vec2(q.x * 0.95, q.y));
	if (r > 1.0 || q.x < -0.05) {
		discard;
	}
	vec3 col = mix(colour, vec3(0.15, 0.08, 0.05), smoothstep(0.72, 0.95, r));
	col = mix(col, vec3(1.0, 0.97, 0.88), smoothstep(0.2, 0.0, length(q - vec2(0.45, 0.25))));
	ALBEDO = col;
}
