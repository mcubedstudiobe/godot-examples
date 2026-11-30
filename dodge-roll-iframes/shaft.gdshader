shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// A slanting shaft of sunlight through a gap in the roof: soft at its edges, brightest at the top, with a
// slow drift of dust moving through it.
#include "res://noise.gdshaderinc"

uniform vec3 colour : source_color = vec3(1.0, 0.85, 0.5);
uniform float strength = 0.22;

void fragment() {
	float across = abs(UV.x - 0.5) * 2.0;
	float edge = smoothstep(1.0, 0.2, across);
	float along = smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.45, UV.y);
	float drift = 0.75 + 0.25 * vnoise(vec2(UV.x * 6.0, UV.y * 3.0 - TIME * 0.12));
	ALBEDO = colour * strength * edge * edge * along * drift;
	ALPHA = 1.0;
}
