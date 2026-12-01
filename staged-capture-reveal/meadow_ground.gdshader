shader_type spatial;
#include "res://noise.gdshaderinc"
// The meadow floor: deep green with slow patches of lighter and bluer grass, fine blade noise, clover and a scatter of tiny
// flowers, all from the world position so it stays put as the camera moves. A damp sheen lifts the shade a little.

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float patch = fbm(p * 0.45);
	float fine = vnoise(p * 26.0) * 0.6 + vnoise(p * 61.0) * 0.4;
	vec3 deep = vec3(0.07, 0.25, 0.1);
	vec3 bright = vec3(0.3, 0.55, 0.17);
	vec3 col = mix(deep, bright, smoothstep(0.3, 0.75, patch));
	col = mix(col, vec3(0.17, 0.36, 0.28), smoothstep(0.6, 0.9, fbm(p * 0.21 + 7.0)) * 0.5);
	col *= 0.82 + 0.34 * fine;
	float clover = dots(p * 7.0, 0.3);
	col = mix(col, vec3(0.18, 0.4, 0.14), clover * 0.5);
	float daisy = dots(p * 3.3, 0.1);
	col = mix(col, vec3(0.98, 0.96, 0.88), daisy * 0.9);
	float butter = dots(p * 2.7 + 5.0, 0.085);
	col = mix(col, vec3(1.0, 0.82, 0.22), butter * 0.9);
	ALBEDO = col;
	ROUGHNESS = 0.78;
	SPECULAR = 0.32;
}
