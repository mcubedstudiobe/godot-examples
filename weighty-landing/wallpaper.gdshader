shader_type spatial;
#include "res://noise.gdshaderinc"
// A kid's wall: night-blue wallpaper with fine stripes and tiny cream stars and moons, over a painted
// panel with a wooden rail. Worked out from the world position.

uniform vec3 paper : source_color = vec3(0.17, 0.25, 0.46);
uniform vec3 paint : source_color = vec3(0.1, 0.28, 0.34);
uniform vec3 rail : source_color = vec3(0.45, 0.27, 0.13);
uniform float rail_y = 1.55;
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 rotate_uv(vec2 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

float star(vec2 p, float r) {
	vec2 q = abs(p);
	return smoothstep(r, r * 0.4, (q.x + q.y) * 0.9 + min(q.x, q.y) * 0.5);
}

void fragment() {
	vec2 p = world_pos.xy;
	vec3 col = paper * (0.9 + 0.2 * fbm(p * 1.1));
	// Fine stripes.
	float stripe = smoothstep(0.35, 0.5, abs(fract(p.x * 2.2) - 0.5) * 2.0);
	col *= 0.9 + 0.12 * stripe;
	// Scattered stars: one in every cell of a loose grid, some skipped.
	vec2 cell = floor(p * 1.7);
	vec2 local = fract(p * 1.7) - 0.5;
	float h = hash21(cell);
	vec2 jitter = (vec2(hash21(cell + 3.1), hash21(cell + 7.7)) - 0.5) * 0.5;
	float mark = star(rotate_uv(local - jitter, h * 3.0), 0.16 * (0.5 + h)) * step(0.45, h);
	col = mix(col, vec3(0.95, 0.86, 0.55), mark * 0.55);
	// The painted panel below the rail, and the rail itself.
	float below = smoothstep(rail_y, rail_y - 0.01, p.y);
	vec3 panel = paint * (0.9 + 0.15 * fbm(p * vec2(0.5, 4.0)));
	float panel_line = smoothstep(0.015, 0.0, abs(fract(p.x * 0.55) - 0.5) - 0.47);
	panel *= 1.0 - 0.4 * panel_line;
	col = mix(col, panel, below);
	float on_rail = smoothstep(0.1, 0.095, abs(p.y - rail_y - 0.05));
	col = mix(col, rail * (0.8 + 0.4 * fbm(vec2(p.x * 1.5, p.y * 30.0))), on_rail);
	ALBEDO = col;
	ROUGHNESS = mix(0.85, 0.45, below);
}
