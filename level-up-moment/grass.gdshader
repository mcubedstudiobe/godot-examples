shader_type spatial;
#include "res://noise.gdshaderinc"
// Mown lawn: broad light and dark stripes, a slow blotchy tone, fine blade noise and a scatter of daisies and
// buttercups. Everything comes from the world position, so it holds still however the camera moves.

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float tone = fbm(p * 0.7);
	float fine = vnoise(p * 22.0);
	float stripe = smoothstep(0.45, 0.55, fract(p.x * 0.3 + 0.1 * sin(p.y * 0.4)));
	vec3 dark = vec3(0.26, 0.58, 0.17);
	vec3 light = vec3(0.45, 0.78, 0.24);
	vec3 col = mix(dark, light, clamp(tone * 0.8 + stripe * 0.35, 0.0, 1.0));
	col *= 0.9 + 0.2 * fine;
	float daisy = dots(p * 2.6, 0.2);
	col = mix(col, vec3(1.0, 0.97, 0.86), daisy);
	float butter = dots(p * 2.1 + 11.0, 0.16);
	col = mix(col, vec3(1.0, 0.82, 0.2), butter);
	ALBEDO = col;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
