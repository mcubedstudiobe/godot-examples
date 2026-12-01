shader_type spatial;
#include "res://noise.gdshaderinc"
// The moor floor: olive turf with patches of purple heather and darker peat, a worn circle of pale gravel inside the
// standing stones and a faint path out of it. It is painted from the world position, so it is the same wherever it is seen.

uniform vec3 turf : source_color = vec3(0.17, 0.2, 0.1);
uniform vec3 turf_light : source_color = vec3(0.3, 0.32, 0.14);
uniform vec3 heather : source_color = vec3(0.36, 0.14, 0.4);
uniform vec3 peat : source_color = vec3(0.1, 0.07, 0.07);
uniform vec3 gravel : source_color = vec3(0.45, 0.4, 0.38);
uniform float circle_radius = 4.6;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	float big = fbm(p * 0.18 + vec2(7.0, 2.0));
	float fine = fbm(p * 2.6);
	float speck = vnoise(p * 14.0);
	vec3 col = mix(turf, turf_light, smoothstep(0.35, 0.7, fine));
	float hz = smoothstep(0.48, 0.64, fbm(p * 0.45 + vec2(1.0, 8.0)));
	col = mix(col, heather * (0.8 + 0.5 * speck), hz * 0.8);
	col = mix(col, peat, smoothstep(0.62, 0.8, big) * 0.7);
	// The trodden circle: gravel inside the stones with a soft, ragged edge, and a path out toward the viewer.
	float r = length(p);
	float ragged = (fbm(p * 1.3) - 0.5) * 0.9;
	float inside = 1.0 - smoothstep(circle_radius - 0.7, circle_radius - 0.1, r + ragged);
	vec3 worn = mix(gravel, gravel * 0.7, smoothstep(0.4, 0.75, fine));
	col = mix(col, worn, inside * 0.85);
	float path = (1.0 - smoothstep(0.35, 0.8, abs(p.x - 0.4 * sin(p.y * 0.35)))) * smoothstep(circle_radius - 0.2, circle_radius + 1.0, r) * step(0.0, p.y) * 0.55;
	col = mix(col, worn * 0.85, path);
	ALBEDO = col;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
