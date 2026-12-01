shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
// A clean line or ring laid on the ground: a dark soft edge so it reads on any floor, a bright body, and a pale centre. It
// fades in at its ends. UV.x runs across the line from -1 to 1 and UV.y along it from 0 to 1.

uniform vec4 colour : source_color = vec4(1.0, 0.2, 0.2, 1.0);
uniform float fade_ends = 1.0;

void fragment() {
	float across = abs(UV.x);
	float edge = 1.0 - smoothstep(0.78, 1.0, across);
	float body = 1.0 - smoothstep(0.5, 0.66, across);
	float core = 1.0 - smoothstep(0.0, 0.3, across);
	float ends = mix(1.0, smoothstep(0.0, 0.04, UV.y) * smoothstep(1.0, 0.96, UV.y), fade_ends);
	vec3 lit = mix(colour.rgb, vec3(1.0), core * 0.4);
	ALBEDO = mix(vec3(0.05, 0.03, 0.06), lit, body);
	ALPHA = colour.a * edge * ends * mix(0.55, 1.0, body);
}
