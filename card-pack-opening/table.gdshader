shader_type spatial;
#include "res://noise.gdshaderinc"
// The shop table: warm wood with long grain, and a dark green playmat with a gold border laid on top of it.

uniform vec3 wood_dark : source_color = vec3(0.23, 0.12, 0.07);
uniform vec3 wood_light : source_color = vec3(0.45, 0.25, 0.13);
uniform vec3 mat_colour : source_color = vec3(0.04, 0.2, 0.2);
uniform vec2 mat_half = vec2(1.05, 0.7);
uniform vec2 mat_centre = vec2(0.05, 0.35);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float rr(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 g = vec2(wpos.x * 2.2, wpos.z * 26.0);
	float grain = fbm(g + vec2(0.0, fbm(g * 0.5) * 2.0));
	float plank = step(0.5, fract(wpos.z * 1.7 + 0.15));
	vec3 wood = mix(wood_dark, wood_light, grain * 0.9 + plank * 0.08);
	vec3 col = wood;
	float rough = 0.5;
	vec2 p = wpos.xz - mat_centre;
	float d = rr(p, mat_half, 0.08);
	float felt = smoothstep(0.004, -0.004, d) * step(0.5, NORMAL.y + 0.5);
	float fib = fbm(wpos.xz * 90.0);
	vec3 mat = mat_colour * (0.8 + 0.4 * fib);
	// a thin gold line inside the mat's edge, and a soft darker centre
	mat = mix(mat, vec3(0.95, 0.72, 0.28), smoothstep(0.004, 0.0, abs(d + 0.035) - 0.004));
	mat *= 0.8 + 0.2 * smoothstep(0.9, 0.0, length(p / mat_half));
	col = mix(col, mat, felt);
	rough = mix(0.8, 0.95, felt);
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = mix(0.25, 0.08, felt);
}
