shader_type sky;
// The sky above the temple: pale gold at the horizon, warm teal overhead, and a sun low behind the roof.

uniform vec3 horizon_colour : source_color = vec3(1.0, 0.86, 0.55);
uniform vec3 top_colour : source_color = vec3(0.35, 0.72, 0.78);
uniform vec3 sun_direction = vec3(0.3, 0.8, 0.5);

void sky() {
	vec3 dir = normalize(EYEDIR);
	float up = clamp(dir.y, 0.0, 1.0);
	vec3 col = mix(horizon_colour, top_colour, smoothstep(0.0, 0.7, up));
	col = mix(col, horizon_colour * 0.6, smoothstep(0.0, -0.3, dir.y));
	float s = max(dot(dir, normalize(sun_direction)), 0.0);
	col += vec3(1.0, 0.85, 0.55) * (pow(s, 12.0) * 0.5 + pow(s, 200.0) * 3.0);
	COLOR = col;
}
