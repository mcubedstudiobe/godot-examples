shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, blend_mix;
#include "res://noise.gdshaderinc"
// A bank of morning mist: a big soft plane whose density drifts slowly sideways. It is thick in the middle of its height and
// fades to nothing at the top, the bottom and the ends, so no edge shows.

uniform vec3 colour : source_color = vec3(0.96, 0.92, 0.86);
uniform float strength = 0.4;
uniform float drift = 0.012;
uniform vec2 scale = vec2(5.0, 1.6);
uniform float seed = 0.0;

void fragment() {
	vec2 uv = UV;
	float cloudy = fbm(vec2(uv.x * scale.x + TIME * drift + seed, uv.y * scale.y + seed * 0.7));
	float shape = smoothstep(0.36, 0.7, cloudy);
	float height = smoothstep(0.0, 0.35, uv.y) * smoothstep(1.0, 0.45, uv.y);
	float ends = smoothstep(0.0, 0.18, uv.x) * smoothstep(1.0, 0.82, uv.x);
	ALBEDO = colour;
	ALPHA = shape * height * ends * strength;
}
