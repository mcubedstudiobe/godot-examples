shader_type spatial;
// A loaf's crust: golden brown, with a few slashes where the baker cut it. UV.x runs round the loaf and UV.y along it.

uniform vec3 crust : source_color = vec3(0.78, 0.46, 0.17);
uniform vec3 crumb : source_color = vec3(0.96, 0.82, 0.55);

void fragment() {
	float d = fract(UV.y * 6.0 - UV.x * 1.6);
	float slash = smoothstep(0.0, 0.05, d) * smoothstep(0.36, 0.3, d);
	float edge = smoothstep(0.0, 0.03, d) * smoothstep(0.42, 0.34, d) - slash;
	float toast = 0.5 + 0.5 * sin(UV.y * 40.0 + UV.x * 12.0);
	vec3 c = mix(crust * 0.92, crust * 1.12, toast * 0.35);
	c = mix(c, crust * 0.55, clamp(edge, 0.0, 1.0));
	c = mix(c, crumb, slash);
	ALBEDO = c;
	ROUGHNESS = mix(0.55, 0.85, slash);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = c * 0.08 + vec3(1.0, 0.8, 0.5) * rim * 0.2;
}
