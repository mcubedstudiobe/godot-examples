shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
#include "res://noise.gdshaderinc"
// A shaft of low sun through the trees: a tall soft band of warm light that is brightest in its middle and fades to nothing at
// every edge, with a slow shimmer on the ambient clock. UV.x runs across the shaft and UV.y down it.

global uniform float ambient_clock;
uniform vec3 colour : source_color = vec3(1.0, 0.78, 0.42);
uniform float strength = 0.22;
uniform float seed_value = 0.0;

void fragment() {
	float across = 1.0 - abs(UV.x * 2.0 - 1.0);
	float soft = smoothstep(0.0, 1.0, across);
	float down = smoothstep(0.0, 0.25, UV.y) * (1.0 - smoothstep(0.55, 1.0, UV.y));
	float shimmer = 0.75 + 0.25 * fbm(vec2(UV.x * 3.0 + seed_value, UV.y * 2.0 - ambient_clock * 0.05));
	ALBEDO = colour * soft * soft * down * shimmer * strength;
	ALPHA = 1.0;
}
