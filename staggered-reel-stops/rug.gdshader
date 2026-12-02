shader_type spatial;
// A round woven rug on the shop floor: concentric bands of raspberry, cream and mint with a soft fringe-shadow at its edge.

uniform vec3 band_a : source_color = vec3(0.98, 0.76, 0.82);
uniform vec3 band_b : source_color = vec3(1.0, 0.94, 0.84);
uniform vec3 band_c : source_color = vec3(0.72, 0.9, 0.84);
uniform float radius = 1.45;

varying vec2 flat_pos;

void vertex() {
	flat_pos = VERTEX.xz;
}

void fragment() {
	float r = length(flat_pos) / radius;
	vec3 c = band_a;
	c = mix(c, band_b, smoothstep(0.015, 0.0, abs(r - 0.86) - 0.05));
	c = mix(c, band_c, smoothstep(0.015, 0.0, abs(r - 0.66) - 0.07));
	c = mix(c, band_b, smoothstep(0.015, 0.0, abs(r - 0.44) - 0.03));
	c = mix(c, band_a * 0.94, smoothstep(0.2, 0.0, r));
	float weave = 0.94 + 0.06 * sin(flat_pos.x * 90.0) * sin(flat_pos.y * 90.0);
	ALBEDO = c * weave;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
