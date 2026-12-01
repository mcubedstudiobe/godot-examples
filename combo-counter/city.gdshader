shader_type spatial;
// A toy building: a flat pastel colour with rows of little windows, some of them lit, on every side wall.
// The haze comes from the environment's fog, so far buildings fade into the sunset.

uniform vec3 base : source_color = vec3(0.9, 0.6, 0.5);
uniform vec3 window_light : source_color = vec3(1.0, 0.78, 0.4);
uniform float seed = 1.0;
uniform float lit_share = 0.45;
uniform vec2 cell = vec2(1.3, 1.7);

varying vec3 wpos;
varying vec3 wnormal;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 17.0) * 43758.5453);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float side = 1.0 - step(0.5, abs(wnormal.y));
	float along = mix(wpos.x, wpos.z, step(0.5, abs(wnormal.x)));
	vec2 g = vec2(along / cell.x, wpos.y / cell.y);
	vec2 f = fract(g);
	vec2 id = floor(g);
	float pane = step(0.2, f.x) * step(f.x, 0.8) * step(0.25, f.y) * step(f.y, 0.75) * side;
	float lit = step(1.0 - lit_share, hash(id)) * pane;
	vec3 shade = base * (0.9 + 0.1 * hash(id + 7.0) * side);
	ALBEDO = mix(shade, shade * 0.35, pane * (1.0 - lit));
	EMISSION = window_light * lit * 1.6;
	ROUGHNESS = 0.9;
}
