shader_type spatial;
render_mode diffuse_burley;
#include "res://noise.gdshaderinc"
// The cobbled path: rounded stones laid in staggered rows along the course, each its own warm grey, pink or sand, with dark mortar between them.
// Worked out from the world position, so the stones stay put as the plush runs over them.

uniform float stone_w = 0.3;
uniform float stone_l = 0.4;
uniform vec3 mortar : source_color = vec3(0.19, 0.14, 0.13);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = vec2(world.x / stone_w, world.z / stone_l);
	float row = floor(p.y);
	p.x += 0.5 * mod(row, 2.0);
	vec2 cell = vec2(floor(p.x), row);
	vec2 f = fract(vec2(p.x, p.y)) - 0.5;
	// A rounded box distance: 0 inside, rising to 1 at the edge.
	vec2 q = abs(f) - vec2(0.36, 0.38);
	float edge = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
	float stone = smoothstep(0.1, 0.02, edge);
	float tone = hash21(cell + 4.0);
	vec3 base = mix(vec3(0.62, 0.54, 0.5), vec3(0.78, 0.62, 0.56), tone);
	base = mix(base, vec3(0.7, 0.66, 0.62), step(0.7, hash21(cell + 9.0)));
	float fleck = vnoise(world.xz * 30.0);
	vec3 col = base * (0.88 + 0.22 * fleck) * (0.85 + 0.3 * (1.0 - length(f)));
	ALBEDO = mix(mortar, col, stone);
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}
