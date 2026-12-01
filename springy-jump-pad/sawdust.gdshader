shader_type spatial;
#include "res://noise.gdshaderinc"
// The ring floor: pale sawdust with pressed footprints of lighter and darker flecks. UV is in metres.

uniform vec3 base : source_color = vec3(0.74, 0.58, 0.36);
uniform vec3 dark : source_color = vec3(0.45, 0.31, 0.18);

void fragment() {
	vec2 p = UV;
	float broad = fbm(p * 0.35);
	float mid = fbm(p * 1.7 + 4.0);
	float fleck = hash21(floor(p * 90.0));
	float chip = step(0.93, fleck) * 0.22 - step(fleck, 0.07) * 0.2;
	vec3 col = mix(dark, base, 0.55 + 0.45 * mid);
	col *= 0.82 + 0.3 * broad;
	col += chip;
	ALBEDO = col;
	ROUGHNESS = 0.95;
	SPECULAR = 0.12;
}
