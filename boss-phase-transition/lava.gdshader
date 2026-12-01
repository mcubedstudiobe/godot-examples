shader_type spatial;
render_mode unshaded, fog_disabled;
#include "res://noise.gdshaderinc"
// Lava in the channels round the arena: a dark crust that drifts slowly, broken by hot orange and yellow where it
// has split. It is drawn unlit and bright, and the scene's glow makes it bloom; the lights near it do the lighting
// of the things around it.

uniform vec3 hot : source_color = vec3(1.0, 0.82, 0.25);
uniform vec3 warm : source_color = vec3(1.0, 0.3, 0.05);
uniform vec3 crust : source_color = vec3(0.12, 0.03, 0.02);
uniform float speed = 0.05;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz * 0.5;
	vec2 flow = vec2(TIME * speed, TIME * speed * 0.6);
	float a = fbm(p * 1.7 + flow);
	float b = fbm(p * 3.1 - flow * 1.6 + a * 1.4);
	float split = smoothstep(0.42, 0.62, b + 0.25 * (a - 0.5));
	vec3 glow = mix(warm, hot, smoothstep(0.55, 0.9, b));
	vec3 colour = mix(crust, glow, split);
	ALBEDO = colour * 1.9;
}
