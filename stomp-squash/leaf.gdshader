shader_type spatial;
render_mode cull_disabled;
#include "res://noise.gdshaderinc"
// A giant fallen leaf you can stand on: a green base fading to gold and a red-brown edge, a pale midrib with side veins
// running out to the edge, blotches of age, and a warm glow as if the low sun came through it. UV.x runs along the leaf
// and UV.y across it (-1 to 1 on the two edges).

uniform vec3 base : source_color = vec3(0.4, 0.5, 0.12);
uniform vec3 gold : source_color = vec3(0.95, 0.66, 0.16);
uniform vec3 edge : source_color = vec3(0.7, 0.24, 0.08);
uniform vec3 vein : source_color = vec3(0.98, 0.84, 0.5);
uniform float seed_value = 0.0;
uniform float veins = 9.0;

void fragment() {
	float along = UV.x;
	float across = UV.y;
	float a = abs(across);
	vec2 q = vec2(along * 6.0 + seed_value * 13.0, across * 2.0);
	float age = fbm(q * 1.4);
	vec3 col = mix(base, gold, smoothstep(0.0, 0.55, along + (age - 0.5) * 0.7));
	col = mix(col, edge, smoothstep(0.62, 1.0, a + (age - 0.5) * 0.5));
	// Side veins run from the midrib out and toward the tip.
	float run = along * veins - a * 1.6;
	float side = smoothstep(0.07, 0.0, abs(fract(run) - 0.5) - 0.42) * smoothstep(0.02, 0.1, a) * (1.0 - smoothstep(0.7, 0.95, a));
	float rib = smoothstep(0.05, 0.0, a - 0.02);
	col = mix(col, vein, max(side * 0.55, rib * 0.9));
	// Small dark spots of age.
	float spots = smoothstep(0.7, 0.9, fbm(q * 4.0 + 5.0));
	col = mix(col, edge * 0.5, spots * 0.5);
	ALBEDO = col;
	ROUGHNESS = 0.6;
	SPECULAR = 0.4;
	BACKLIGHT = col * 0.5;
	EMISSION = col * 0.12;
}
