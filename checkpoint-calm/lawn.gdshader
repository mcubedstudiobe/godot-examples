shader_type spatial;
render_mode diffuse_burley;
#include "res://noise.gdshaderinc"
// The garden lawn: mown in stripes across the course, a little lighter in the broad patches, with clover specks. Worked out from the world
// position, so it needs no texture.

uniform vec3 deep : source_color = vec3(0.16, 0.36, 0.2);
uniform vec3 light : source_color = vec3(0.3, 0.56, 0.28);
uniform vec3 bed : source_color = vec3(0.34, 0.2, 0.16);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	float stripe = smoothstep(0.42, 0.58, abs(fract(p.y / 2.4) - 0.5) * 2.0);
	float broad = fbm(p * 0.3);
	float fine = fbm(p * 3.2 + 2.0);
	vec3 col = mix(deep, light, clamp(0.25 + 0.5 * broad + 0.22 * stripe, 0.0, 1.0));
	col *= 0.9 + 0.2 * fine;
	col = mix(col, vec3(0.95, 0.92, 0.75), 0.5 * dots(p * 5.5, 0.14));
	ALBEDO = col;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
