shader_type spatial;
#include "res://crowd_pop.gdshaderinc"
// A bobble hat's wool: the crown takes the first colour and the band and the bobble the second (the vertex colour says which), a rib across it, and the same pop as the
// spectator wearing it.

instance uniform vec3 colour_a : source_color = vec3(0.9, 0.2, 0.2);
instance uniform vec3 colour_b : source_color = vec3(1.0, 1.0, 1.0);
uniform float ribs = 70.0;

void vertex() {
	VERTEX = crowd_vertex(VERTEX);
}

void fragment() {
	ALBEDO = mix(colour_a, colour_b, COLOR.r) * (0.84 + 0.16 * sin(UV.x * ribs));
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	EMISSION = ALBEDO * 0.12;
}
