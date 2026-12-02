shader_type spatial;
render_mode diffuse_burley;
#include "res://noise.gdshaderinc"
// The ledge the path runs along, in one material: dry sunlit turf with bare earth showing through in patches, and, on its sides, the crumbling rock face
// of the cliff in horizontal bands. Worked out from the world position, so it needs no texture.

uniform vec3 deep : source_color = vec3(0.34, 0.4, 0.17);
uniform vec3 light : source_color = vec3(0.6, 0.58, 0.26);
uniform vec3 earth : source_color = vec3(0.55, 0.38, 0.27);
uniform vec3 rock_dark : source_color = vec3(0.4, 0.3, 0.3);
uniform vec3 rock_light : source_color = vec3(0.72, 0.58, 0.5);

varying vec3 world;
varying vec3 normal_world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_world = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 p = world.xz;
	float broad = fbm(p * 0.28);
	float fine = fbm(p * 3.4 + 2.0);
	vec3 col = mix(deep, light, clamp(0.2 + 0.7 * broad + 0.25 * fine, 0.0, 1.0));
	float bare = smoothstep(0.58, 0.72, fbm(p * 0.9 + 7.0));
	col = mix(col, earth * (0.85 + 0.3 * fine), bare);
	col = mix(col, vec3(0.98, 0.9, 0.55), 0.55 * dots(p * 5.0, 0.13));
	col = mix(col, vec3(0.95, 0.5, 0.55), 0.6 * dots(p * 3.1 + 5.0, 0.11));
	float wall = 1.0 - smoothstep(0.35, 0.65, normal_world.y);
	float strata = 0.5 + 0.5 * sin(world.y * 16.0 + fbm(vec2(world.x + world.z, world.y * 3.0)) * 4.0);
	vec3 rock = mix(rock_dark, rock_light, clamp(0.35 + 0.4 * strata + 0.3 * fine, 0.0, 1.0));
	col = mix(col, rock, wall);
	ALBEDO = col;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
