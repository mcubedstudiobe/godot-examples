shader_type spatial;
render_mode diffuse_burley;
#include "res://noise.gdshaderinc"
// The flagstone path: rounded flat stones laid in staggered rows along the ledge, each its own warm sand, rose or grey, with dark earth between them.
// Worked out from the world position, so the stones stay put as the plush runs over them.

uniform float stone_w = 0.3;
uniform float stone_l = 0.4;
uniform vec3 mortar : source_color = vec3(0.24, 0.17, 0.14);
uniform vec3 sand : source_color = vec3(0.76, 0.62, 0.46);
uniform vec3 rose : source_color = vec3(0.84, 0.62, 0.52);
uniform vec3 grey : source_color = vec3(0.68, 0.64, 0.6);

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
	vec3 base = mix(sand, rose, tone);
	base = mix(base, grey, step(0.7, hash21(cell + 9.0)));
	float fleck = vnoise(world.xz * 30.0);
	vec3 col = base * (0.88 + 0.22 * fleck) * (0.85 + 0.3 * (1.0 - length(f)));
	ALBEDO = mix(mortar, col, stone);
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}
