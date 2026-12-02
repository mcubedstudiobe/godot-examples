shader_type spatial;
render_mode cull_disabled;
// Candy stripes for the awning and the wainscot: two colours in bands across U, with a scalloped lower edge on the awning
// (`scallops` above zero), cut away with alpha. The bands are fixed to the mesh, so they stay put.

uniform vec3 colour_a : source_color = vec3(0.93, 0.28, 0.46);
uniform vec3 colour_b : source_color = vec3(1.0, 0.95, 0.9);
uniform float bands = 14.0;
uniform float scallops = 0.0;
uniform float scallop_depth = 0.08;
uniform float gloss = 0.5;

void fragment() {
	float stripe = step(0.5, fract(UV.x * bands));
	vec3 c = mix(colour_a, colour_b, stripe);
	if (scallops > 0.0) {
		float bump = abs(fract(UV.x * scallops) - 0.5) * 2.0;
		float edge = 1.0 - scallop_depth * (1.0 - bump * bump);
		if (UV.y > edge) {
			discard;
		}
		c = mix(c, c * 0.8, smoothstep(edge - 0.03, edge, UV.y));
	}
	ALBEDO = c;
	ROUGHNESS = gloss;
}
