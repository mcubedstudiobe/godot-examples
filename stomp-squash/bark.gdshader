shader_type spatial;
#include "res://noise.gdshaderinc"
// Tree bark and a mossy log: long vertical furrows, a warm light on the ridges, and moss that gathers low down and on top.
// UV.x runs round the trunk and UV.y along it (a lathe or a cylinder mesh).

uniform vec3 bark : source_color = vec3(0.26, 0.15, 0.09);
uniform vec3 ridge : source_color = vec3(0.5, 0.3, 0.16);
uniform vec3 moss : source_color = vec3(0.26, 0.38, 0.12);
uniform vec3 moss_light : source_color = vec3(0.5, 0.6, 0.2);
uniform float moss_amount = 0.5;
uniform float furrows = 18.0;
uniform float length_scale = 1.0;
uniform float seed_value = 0.0;
uniform float lying = 0.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 q = vec2(UV.x * furrows, UV.y * 6.0 * length_scale + seed_value * 10.0);
	float n = fbm(vec2(q.x, q.y * 0.22));
	float groove = smoothstep(0.35, 0.6, n);
	vec3 col = mix(bark, ridge, groove * 0.8);
	col *= 0.8 + 0.4 * fbm(q * vec2(0.5, 1.2) + 3.0);
	// Moss: more of it low on a standing trunk, and on the top of a lying one.
	float low = lying > 0.5 ? smoothstep(0.1, 0.8, world.y) : 1.0 - smoothstep(0.2, 3.5, world.y);
	float m = smoothstep(0.42, 0.66, fbm(vec2(UV.x * 7.0, UV.y * 5.0 * length_scale) + seed_value * 7.0) + low * moss_amount * 0.55 - 0.2);
	col = mix(col, mix(moss, moss_light, fbm(q * 2.0)), clamp(m, 0.0, 1.0) * 0.9);
	ALBEDO = col;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = vec3(1.0, 0.7, 0.35) * rim * 0.25 + col * 0.05;
}
