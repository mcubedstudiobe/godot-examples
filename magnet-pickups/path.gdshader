shader_type spatial;
render_mode blend_mix, depth_draw_never;
#include "res://noise.gdshaderinc"
// The walked path: packed warm earth, soft ragged edges, pebbles, and a scatter of small glowing
// stones that lead the eye along it. UV.x runs across the path, UV.y along it in metres.

uniform vec3 earth_a : source_color = vec3(0.55, 0.38, 0.32);
uniform vec3 earth_b : source_color = vec3(0.82, 0.6, 0.45);
uniform vec3 glow : source_color = vec3(0.45, 0.85, 1.0);

void fragment() {
	float across = abs(UV.x * 2.0 - 1.0);
	vec2 p = vec2(UV.x * 3.0, UV.y * 0.7);
	float n = fbm(p * 6.0);
	float edge = across + (n - 0.5) * 0.28;
	float alpha = smoothstep(1.0, 0.7, edge);
	vec3 col = mix(earth_a, earth_b, smoothstep(0.25, 0.8, fbm(p * 14.0)));
	// Worn centre, a little darker and softer at the verges.
	col *= 1.0 - 0.35 * smoothstep(0.6, 1.0, across);
	float stones = dots(vec2(UV.x * 9.0, UV.y * 2.4), 0.2);
	col = mix(col, col * 1.5 + 0.05, stones * 0.6);
	ALBEDO = col;
	float lit = dots(vec2(UV.x * 5.0 + 3.0, UV.y * 1.3), 0.11) * (0.6 + 0.4 * sin(TIME * 1.1 + UV.y * 3.0));
	EMISSION = glow * lit * 1.2;
	ROUGHNESS = 0.9;
	ALPHA = alpha;
}
