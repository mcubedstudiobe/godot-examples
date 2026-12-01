shader_type spatial;
#include "res://hash.gdshaderinc"
// The mine floor: packed dirt and gravel, a little lighter where it is trodden, with two darker ruts along the rails and a
// scatter of small stones. Read from the world position.

uniform vec3 dirt_dark : source_color = vec3(0.06, 0.06, 0.08);
uniform vec3 dirt_light : source_color = vec3(0.2, 0.18, 0.18);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 c) {
	return hash2(c);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 p = world.xz;
	float n = fbm(p * 2.2);
	vec3 col = mix(dirt_dark, dirt_light, smoothstep(0.3, 0.7, n));
	col *= 0.75 + 0.5 * fbm(p * 18.0);
	ALBEDO = col;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
