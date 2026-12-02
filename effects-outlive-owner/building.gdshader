shader_type spatial;
render_mode cull_back;
// A distant building, drawn as a dark block with a grid of windows, some of them lit. The windows come from the block's own size, so every face reads
// as floors of rooms; lit ones glow warm or cold white, and the walls pick up a little of the city's glow toward the ground.

uniform vec3 wall : source_color = vec3(0.04, 0.05, 0.1);
uniform vec3 wall_top : source_color = vec3(0.07, 0.08, 0.16);
uniform float lit_share = 0.38;
uniform float floor_height = 0.9;
uniform float bay_width = 0.9;
uniform float seed = 1.0;
uniform float glow = 0.55;

varying vec3 local;
varying vec3 world;
varying vec3 normal_local;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	local = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_local = NORMAL;
}

void fragment() {
	// The face's own horizontal coordinate: along x on the faces that look along z, along z on the others.
	float across = abs(normal_local.x) > 0.5 ? local.z : local.x;
	float side = abs(normal_local.y) > 0.5 ? 0.0 : 1.0;
	vec2 cell = vec2(floor(across / bay_width), floor(local.y / floor_height));
	vec2 inside = vec2(fract(across / bay_width), fract(local.y / floor_height));
	float window = step(0.2, inside.x) * step(inside.x, 0.8) * step(0.25, inside.y) * step(inside.y, 0.75) * side;
	float h = hash12(cell + seed * 17.0 + (abs(normal_local.x) > 0.5 ? 31.0 : 0.0));
	float lit = step(1.0 - lit_share, h) * window;
	float warm = step(0.55, hash12(cell * 1.7 + seed));
	vec3 lamp = mix(vec3(1.0, 0.82, 0.5), vec3(0.75, 0.9, 1.0), warm * 0.65);
	vec3 col = mix(wall_top, wall, clamp(1.0 - local.y * 0.02, 0.0, 1.0));
	ALBEDO = col;
	ROUGHNESS = 1.0;
	EMISSION = lamp * lit * (0.55 + 0.6 * h) * glow + wall * 0.0;
}
