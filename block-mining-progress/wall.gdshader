shader_type spatial;
#include "res://hash.gdshaderinc"
// The mine's own rock: the cave walls, the ceiling and the pile in the cart. The same mottled stone as the rock you mine, without
// its fractures, in a darker, cooler tone so the rock in front stands out. Noise is read from the world position, so the lumps
// that make up a wall blend into each other.

uniform vec3 dark : source_color = vec3(0.07, 0.085, 0.14);
uniform vec3 light : source_color = vec3(0.22, 0.25, 0.36);
uniform vec3 warm : source_color = vec3(0.27, 0.22, 0.22);
uniform float mottle = 3.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec3 c) {
	return hash3(c);
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}

float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec3(11.3, 5.7, 8.1);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	float n = fbm(world * mottle);
	vec3 col = mix(dark, light, smoothstep(0.25, 0.75, n));
	col = mix(col, warm, smoothstep(0.55, 0.8, fbm(world * 1.3 + 4.0)) * 0.6);
	col *= 0.8 + 0.4 * fbm(world * 13.0);
	float strata = 0.5 + 0.5 * sin((world.y + 0.4 * n) * 11.0);
	col *= 0.9 + 0.12 * strata;
	ALBEDO = col;
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
}
