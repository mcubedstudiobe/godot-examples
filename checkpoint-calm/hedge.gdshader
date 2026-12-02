shader_type spatial;
render_mode diffuse_burley;
#include "res://noise.gdshaderinc"
// A clipped hedge: dense deep-green leaves in clumps, lighter on the tops and in specks, with a few small pink blossoms. Worked out in the
// world's space, so a long hedge made of several pieces reads as one.

uniform vec3 deep : source_color = vec3(0.07, 0.24, 0.15);
uniform vec3 leaf : source_color = vec3(0.24, 0.5, 0.22);
uniform vec3 blossom : source_color = vec3(1.0, 0.62, 0.72);

varying vec3 world;
varying vec3 normal_world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_world = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 p = world.xz * 3.0 + vec2(world.y * 4.0, 0.0);
	float clump = fbm(p * 1.4 + world.y * 2.0);
	float speck = vnoise(vec2(world.x * 22.0 + world.z * 17.0, world.y * 26.0));
	float top = clamp(normal_world.y * 0.6 + 0.4, 0.0, 1.0);
	vec3 col = mix(deep, leaf, clamp(clump * 0.9 + speck * 0.3 + top * 0.25, 0.0, 1.0));
	float flower = step(0.9, hash21(floor(vec2(world.x * 9.0 + world.z * 7.0, world.y * 9.0)) + 3.0)) * smoothstep(0.3, 0.7, clump);
	col = mix(col, blossom, flower * 0.85);
	ALBEDO = col;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
