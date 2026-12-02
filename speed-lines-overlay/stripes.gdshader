shader_type spatial;
render_mode cull_disabled;
// Awning cloth and bunting flags: coloured stripes across the surface (stripes along u), with a scalloped, slightly shiny weave.
uniform vec3 colour_a : source_color = vec3(1.0, 0.4, 0.45);
uniform vec3 colour_b : source_color = vec3(1.0, 0.95, 0.88);
uniform float stripes = 8.0;
uniform float shine = 0.35;
uniform float glow = 0.0;
varying vec2 st;

void vertex() {
	st = UV;
}

void fragment() {
	float s = step(0.5, fract(st.x * stripes));
	vec3 c = mix(colour_a, colour_b, s);
	float weave = 0.5 + 0.5 * sin(st.x * 900.0) * sin(st.y * 900.0);
	c *= 0.94 + 0.06 * weave;
	ALBEDO = c;
	ROUGHNESS = 0.7;
	SPECULAR = shine;
	EMISSION = c * glow;
}
