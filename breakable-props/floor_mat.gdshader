shader_type spatial;
#include "res://noise.gdshaderinc"
// Rubber mats for the smash room's floor: square tiles with a groove between them, a fine speckle, and a
// hazard stripe of yellow and black near the back wall.

uniform vec3 rubber : source_color = vec3(0.13, 0.145, 0.19);
uniform vec3 hazard : source_color = vec3(0.95, 0.72, 0.1);
uniform float tile = 0.6;
uniform float stripe_z0 = -2.05;
uniform float stripe_z1 = -1.78;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 t = wpos.xz / tile;
	vec2 f = abs(fract(t) - 0.5);
	float groove = smoothstep(0.47, 0.5, max(f.x, f.y));
	float speckle = hash21(wpos.xz * 9.0);
	vec3 col = rubber * (0.85 + 0.3 * fbm(wpos.xz * 2.0)) * (0.92 + 0.16 * speckle);
	col = mix(col, rubber * 0.35, groove);
	float in_stripe = step(stripe_z0, wpos.z) * step(wpos.z, stripe_z1);
	float diag = step(0.5, fract((wpos.x + wpos.z) * 2.2));
	col = mix(col, mix(hazard, vec3(0.06), diag), in_stripe);
	ALBEDO = col;
	ROUGHNESS = mix(0.55, 0.85, speckle);
	SPECULAR = 0.35;
}
