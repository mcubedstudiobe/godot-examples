shader_type spatial;
#include "res://crowd_pop.gdshaderinc"
// A knitted scarf. Its pattern (stripes and ribs) is a small texture this spectator's own jobs bake pixel by pixel, so no two scarves are alike.

uniform sampler2D pattern : source_color, filter_linear, repeat_enable;

void vertex() {
	VERTEX = crowd_vertex(VERTEX);
}

void fragment() {
	ALBEDO = texture(pattern, UV).rgb;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	EMISSION = ALBEDO * 0.12;
}
