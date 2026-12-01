shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
#include "res://noise.gdshaderinc"
// A brazier's flame: a camera-facing quad with a tongue of fire that wavers and rises, hot at its base and red at its
// tip. The quad is wider and taller than the flame, and the flame is faded to nothing before the edge.

uniform float seed = 0.0;
uniform float strength = 1.6;

void vertex() {
	mat4 face = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	face[0] *= scale.x;
	face[1] *= scale.y;
	face[2] *= scale.z;
	MODELVIEW_MATRIX = VIEW_MATRIX * face;
}

void fragment() {
	vec2 uv = UV;
	float y = 1.0 - uv.y;
	float sway = (fbm(vec2(y * 2.5 - TIME * 1.7 + seed, seed * 3.0)) - 0.5) * 0.45 * y;
	float x = (uv.x - 0.5 + sway) * 2.0;
	float width = mix(0.7, 0.05, pow(y, 0.75));
	float body = smoothstep(width, width * 0.15, abs(x));
	float flick = fbm(vec2(uv.x * 3.0 + seed, y * 3.2 - TIME * 2.6));
	float tongue = body * smoothstep(0.0, 0.35, flick + (1.0 - y) * 0.55 - y * 0.55);
	float fade = smoothstep(1.0, 0.7, y) * smoothstep(0.0, 0.05, y);
	vec3 base = vec3(1.0, 0.9, 0.45);
	vec3 tip = vec3(1.0, 0.25, 0.04);
	ALBEDO = mix(base, tip, pow(y, 0.8)) * tongue * fade * strength;
}
