shader_type spatial;
#include "res://noise.gdshaderinc"
// A townhouse wall: plaster in one colour, a grid of windows with shutters, and a darker base. It works in the box's own
// space, so it fits any wall: `u` runs along the face the camera sees and `v` up it.

uniform vec3 wall : source_color = vec3(0.92, 0.78, 0.55);
uniform vec3 shutter : source_color = vec3(0.2, 0.42, 0.55);
uniform vec2 window_grid = vec2(1.9, 2.5);
uniform float floors = 3.0;
uniform float shade = 1.0;
uniform float box_height = 8.0;

varying vec3 local;
varying vec3 local_normal;

void vertex() {
	local = VERTEX;
	local_normal = NORMAL;
}

void fragment() {
	float u = abs(local_normal.z) > 0.5 ? local.x : local.z;
	float v = local.y + box_height * 0.5;
	vec3 c = wall * (0.92 + 0.12 * fbm(vec2(u, v) * 1.7));
	float on_face = step(0.5, max(abs(local_normal.z), abs(local_normal.x)));
	vec2 cell = vec2(u, v) / window_grid;
	vec2 f = fract(cell);
	vec2 id = floor(cell);
	// A window: a dark pane inside a pale frame, a shutter either side, and a sill under it.
	vec2 q = (f - vec2(0.5, 0.58)) * window_grid;
	float pane = step(abs(q.x), 0.34) * step(abs(q.y), 0.55);
	float frame = step(abs(q.x), 0.42) * step(abs(q.y), 0.63) - pane;
	float shut = step(abs(q.x), 0.7) * step(abs(q.y), 0.6) * (1.0 - step(abs(q.x), 0.43));
	float sill = step(abs(q.x), 0.5) * step(abs(q.y + 0.68), 0.06);
	float has = step(0.7, 1.0) * on_face * step(window_grid.y * 0.4, v) * step(v, window_grid.y * floors);
	float lit = step(0.5, hash21(id + 3.0));
	vec3 glass = mix(vec3(0.16, 0.24, 0.34), vec3(0.42, 0.46, 0.5), lit * 0.5);
	c = mix(c, vec3(0.97, 0.94, 0.88), (frame + sill) * has);
	c = mix(c, shutter * (0.85 + 0.3 * hash21(id + 9.0)), shut * has);
	c = mix(c, glass, pane * has);
	c = mix(c, c * 0.62, 1.0 - smoothstep(0.3, 0.9, v));
	ALBEDO = c * shade;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
