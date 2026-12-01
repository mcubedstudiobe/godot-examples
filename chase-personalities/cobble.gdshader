shader_type spatial;
#include "res://noise.gdshaderinc"
// The square's cobbles: staggered rows of stones in warm greys and tans, dark grout between them, each stone a little
// domed. It is laid out in world metres, so every stone is the same size wherever the camera is. A paler paved ring round
// the fountain and a darker worn lane through the middle break the field up.

uniform vec3 tone_a : source_color = vec3(0.40, 0.30, 0.22);
uniform vec3 tone_b : source_color = vec3(0.33, 0.27, 0.22);
uniform vec3 tone_c : source_color = vec3(0.45, 0.29, 0.18);
uniform vec3 grout : source_color = vec3(0.19, 0.15, 0.12);
uniform vec2 ring_centre = vec2(6.3, -3.0);
uniform float ring_radius = 3.4;
uniform vec3 ring_tone : source_color = vec3(0.50, 0.42, 0.34);
uniform float row_height = 0.36;

varying vec2 ground;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float row = floor(ground.y / row_height);
	float stone_w = 0.42 + 0.14 * hash21(vec2(row, 3.0));
	float x = ground.x + row * 0.37;
	float col = floor(x / stone_w);
	vec2 id = vec2(col, row);
	vec2 f = vec2(fract(x / stone_w), fract(ground.y / row_height));
	float r = hash21(id * 1.7 + 11.0);
	float r2 = hash21(id * 2.9 + 5.0);
	vec3 stone = mix(mix(tone_a, tone_b, step(0.5, r)), tone_c, step(0.82, r2));
	stone *= 0.95 + 0.1 * hash21(id + 41.0);
	// Worn patches and a paler ring round the fountain.
	float wear = fbm(ground * 0.35);
	stone = mix(stone, stone * 0.8, smoothstep(0.45, 0.8, wear) * 0.6);
	float ring = 1.0 - smoothstep(ring_radius, ring_radius + 1.2, length(ground - ring_centre));
	stone = mix(stone, ring_tone * (0.88 + 0.2 * hash21(id + 7.0)), ring * 0.65);
	float edge = min(min(f.x * stone_w, (1.0 - f.x) * stone_w), min(f.y * row_height, (1.0 - f.y) * row_height));
	float body = smoothstep(0.012, 0.03, edge);
	float dome = smoothstep(0.0, 0.1, edge);
	ALBEDO = mix(grout, stone, body) * (0.93 + 0.1 * dome);
	ROUGHNESS = 0.88;
	SPECULAR = 0.25;
	float hx = dFdx(dome);
	float hy = dFdy(dome);
	NORMAL_MAP = vec3(0.5 - hx * 0.9, 0.5 - hy * 0.9, 1.0);
	NORMAL_MAP_DEPTH = 0.8;
}
