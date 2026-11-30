shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
#include "res://noise.gdshaderinc"
// The walked path: pale flat stones set in packed earth, with mossy ragged edges. UV.x runs across
// the path, UV.y along it in metres.

uniform vec3 earth : source_color = vec3(0.5, 0.4, 0.32);
uniform vec3 stone_a : source_color = vec3(0.85, 0.76, 0.62);
uniform vec3 stone_b : source_color = vec3(1.0, 0.92, 0.74);
uniform vec3 moss : source_color = vec3(0.1, 0.4, 0.38);
uniform float width_metres = 3.45;
uniform float cell_metres = 0.38;

vec2 hash22(vec2 p) {
	return vec2(hash21(p), hash21(p + vec2(5.2, 1.3)));
}

// x: distance to the nearest stone centre, y: how far inside its stone (nearest edge), z: a random id.
vec3 stones(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 r = g + hash22(i + g) * 0.8 + 0.1 - f;
			float d = length(r);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = i + g;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec3(d1, d2 - d1, hash21(id));
}

void fragment() {
	float across = abs(UV.x * 2.0 - 1.0);
	vec2 world = vec2(UV.x * width_metres, UV.y);
	vec3 s = stones(world / cell_metres);
	float n = fbm(world * 3.0);
	float edge = across + (n - 0.5) * 0.3;
	float alpha = smoothstep(1.0, 0.72, edge);
	float inside = smoothstep(0.02, 0.1, s.y + (n - 0.5) * 0.04);
	vec3 stone = mix(stone_a, stone_b, s.z) * (0.85 + 0.25 * vnoise(world * 22.0));
	vec3 col = mix(earth * (0.8 + 0.4 * n), stone, inside);
	// Moss creeps in from the verges and settles in the gaps.
	float creep = smoothstep(0.6, 0.98, edge + (1.0 - inside) * 0.15);
	col = mix(col, moss, creep * 0.8);
	ALBEDO = col;
	EMISSION = stone * inside * 0.16;
	ROUGHNESS = mix(0.95, 0.6, inside);
	ALPHA = alpha;
}
