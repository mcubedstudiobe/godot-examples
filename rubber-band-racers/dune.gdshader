shader_type spatial;
render_mode cull_back;
#include "res://noise.gdshaderinc"
// The far dunes: warm sand, shaded by the slope's own facing so every ridge reads as a form from far away (a fixed, low light
// from one side that does not turn with the camera), with a patchy cover of dune grass on the higher, gentler ground.

uniform vec3 sand_lit : source_color = vec3(0.95, 0.78, 0.48);
uniform vec3 sand_shade : source_color = vec3(0.62, 0.42, 0.24);
uniform vec3 grass : source_color = vec3(0.30, 0.52, 0.2);
uniform vec3 light_from = vec3(-0.55, 0.45, 0.7);
uniform float grass_from = 4.0;
uniform float grass_span = 9.0;

varying vec3 wpos;
varying vec3 wnormal;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 n = normalize(wnormal);
	float lit = clamp(dot(n, normalize(light_from)) * 0.5 + 0.5, 0.0, 1.0);
	vec3 col = mix(sand_shade, sand_lit, smoothstep(0.25, 0.8, lit));
	float cover = smoothstep(grass_from, grass_from + grass_span, wpos.y + (fbm(wpos.xz * 0.04) - 0.5) * 9.0);
	cover *= smoothstep(0.55, 0.85, n.y);
	col = mix(col, grass * mix(0.7, 1.0, lit), cover * 0.85);
	ALBEDO = col;
	ROUGHNESS = 0.95;
	SPECULAR = 0.05;
}
