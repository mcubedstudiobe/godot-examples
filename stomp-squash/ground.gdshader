shader_type spatial;
#include "res://noise.gdshaderinc"
// The forest floor: dark soil under a litter of fallen leaves in golds, oranges and reds, patches of moss, and fine pine
// needles. It is painted from the world position, so it is the same wherever it is seen.

uniform vec3 soil : source_color = vec3(0.2, 0.12, 0.07);
uniform vec3 moss : source_color = vec3(0.24, 0.34, 0.1);
uniform vec3 moss_light : source_color = vec3(0.42, 0.5, 0.15);
uniform vec3 gold : source_color = vec3(0.95, 0.68, 0.18);
uniform vec3 orange : source_color = vec3(0.86, 0.4, 0.1);
uniform vec3 red : source_color = vec3(0.6, 0.16, 0.08);
uniform vec3 needle : source_color = vec3(0.55, 0.36, 0.16);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// A fallen leaf lying at a random angle in each cell: an elongated blob, one per cell.
float litter(vec2 p, float size, out float which) {
	vec2 i = floor(p);
	vec2 f = fract(p) - 0.5;
	float a = hash21(i + 7.3) * 6.2832;
	vec2 q = vec2(cos(a) * f.x + sin(a) * f.y, -sin(a) * f.x + cos(a) * f.y);
	which = hash21(i + 2.1);
	float keep = step(0.3, hash21(i + 5.5));
	return smoothstep(size, size * 0.5, length(q * vec2(0.62, 1.5))) * keep;
}

void fragment() {
	vec2 p = world.xz;
	float big = fbm(p * 0.35 + vec2(4.0, 1.0));
	float fine = fbm(p * 3.0);
	vec3 col = mix(soil, soil * 1.5, fine);
	// Moss in patches.
	float m = smoothstep(0.5, 0.68, fbm(p * 0.6 + vec2(9.0, 3.0)));
	col = mix(col, mix(moss, moss_light, fine), m * 0.85);
	// Three layers of leaves: the small ones under, the big ones over.
	float w;
	float l1 = litter(p * 3.2 + vec2(1.3, 8.1), 0.42, w);
	vec3 c1 = w < 0.4 ? gold : (w < 0.75 ? orange : red);
	col = mix(col, c1 * (0.6 + 0.5 * fine), l1 * 0.8);
	float l2 = litter(p * 1.9 + vec2(5.7, 2.2), 0.4, w);
	vec3 c2 = w < 0.45 ? orange : (w < 0.8 ? gold : red);
	col = mix(col, c2 * (0.7 + 0.5 * fine), l2 * (1.0 - 0.6 * m));
	float l3 = litter(p * 1.1 + vec2(2.0, 4.4), 0.38, w);
	vec3 c3 = w < 0.5 ? gold : orange;
	col = mix(col, c3 * (0.8 + 0.4 * fine), l3 * (1.0 - 0.7 * m) * 0.9);
	// Fine needles: short bright streaks.
	vec2 s = vec2(p.x * 22.0 + p.y * 9.0, p.y * 4.0);
	float streak = smoothstep(0.82, 0.95, vnoise(s)) * smoothstep(0.5, 0.7, big);
	col = mix(col, needle, streak * 0.5);
	ALBEDO = col;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	EMISSION = col * 0.1;
}
