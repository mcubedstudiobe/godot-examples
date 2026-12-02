shader_type spatial;
// A paper party hat: bright spiral stripes up the cone, and a scatter of gold flecks. The stripes follow the cone's own UV: u runs round it
// and v runs up it.

uniform vec3 stripe_a : source_color = vec3(1.0, 0.3, 0.45);
uniform vec3 stripe_b : source_color = vec3(1.0, 0.82, 0.25);
uniform vec3 stripe_c : source_color = vec3(0.3, 0.78, 0.95);

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	float spiral = fract(UV.x * 6.0 + UV.y * 3.0);
	vec3 col = spiral < 0.34 ? stripe_a : (spiral < 0.67 ? stripe_b : stripe_c);
	float edge = smoothstep(0.0, 0.03, fract(spiral * 3.0)) * smoothstep(1.0, 0.97, fract(spiral * 3.0));
	col *= 0.78 + 0.22 * edge;
	vec2 cell = vec2(UV.x * 70.0, UV.y * 40.0);
	float fleck = step(0.93, hash12(floor(cell))) * smoothstep(0.5, 0.2, length(fract(cell) - 0.5));
	col = mix(col, vec3(1.0, 0.9, 0.55), fleck);
	ALBEDO = col;
	ROUGHNESS = 0.55;
	EMISSION = col * 0.12 + vec3(1.0, 0.9, 0.55) * fleck * 0.6;
}
