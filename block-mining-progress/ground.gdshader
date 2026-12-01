shader_type spatial;
#include "res://hash.gdshaderinc"
// The mine floor: packed earth with cobbles and gravel pressed into it, a darker rut along the rails and a few loose flat
// stones. Read from the world position. Each stone is a cell of a jittered grid, shaded as a dome (lighter on top and towards
// the lantern, dark in the crevice between neighbours), so the floor reads as rock and earth, never as a soft cloud.

uniform vec3 earth : source_color = vec3(0.075, 0.055, 0.04);
uniform vec3 stone_a : source_color = vec3(0.2, 0.15, 0.11);
uniform vec3 stone_b : source_color = vec3(0.15, 0.14, 0.14);
uniform vec3 stone_c : source_color = vec3(0.24, 0.18, 0.12);
// The rails' x range: the packed ballast between and a little beyond them.
uniform vec2 track = vec2(0.8, 1.6);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Nearest and second nearest feature point of a jittered grid. Returns the distance to the nearest (x), the gap to the second
// (y, 0 on the line between two stones) and a number for the stone (z).
vec3 cells(vec2 p) {
	vec2 base = floor(p);
	vec2 fr = fract(p);
	float f1 = 9.0;
	float f2 = 9.0;
	float id = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = vec2(hash2(base + g + 3.1), hash2(base + g + 91.7));
			float d = length(g + 0.15 + 0.7 * o - fr);
			if (d < f1) {
				f2 = f1;
				f1 = d;
				id = hash2(base + g + 17.3);
			} else if (d < f2) {
				f2 = d;
			}
		}
	}
	return vec3(f1, f2 - f1, id);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

// One layer of stones at `scale` cells per metre: colour and how domed the stone is there (0 in a crevice).
void layer(vec2 p, float scale, float present, out vec3 tint, out float dome, out float own) {
	vec3 c = cells((p + 0.18 * vec2(vnoise(p * 3.1), vnoise(p * 3.1 + 9.0)) / scale * scale) * scale);
	own = step(present, c.z);
	vec3 pick = c.z < 0.66 ? (c.z < 0.33 ? stone_a : stone_b) : stone_c;
	tint = pick * (0.7 + 0.6 * hash2(vec2(c.z * 91.0, 4.0)));
	dome = smoothstep(0.0, 0.1, c.y) * (1.0 - 0.4 * smoothstep(0.1, 0.5, c.x));
}

void fragment() {
	vec2 p = world.xz;
	vec3 col = earth * (0.75 + 0.5 * vnoise(p * 3.0)) * (0.8 + 0.4 * vnoise(p * 17.0));
	vec3 tint;
	float dome;
	float own;
	// Gravel first, then the cobbles over it.
	layer(p, 40.0, 0.45, tint, dome, own);
	col = mix(col, tint * (0.8 + 0.25 * dome), own * smoothstep(0.0, 0.4, dome));
	layer(p + 7.3, 9.0, 0.9, tint, dome, own);
	float lit = 0.5 + 0.5 * vnoise(p * 9.0 + 3.0);
	col = mix(col, tint * (0.75 + 0.3 * dome) * (0.85 + 0.3 * lit), own * 0.85 * smoothstep(0.0, 0.3, dome));
	// A darker, finer bed of ballast between the rails.
	float between = smoothstep(track.x - 0.25, track.x - 0.05, p.x) * (1.0 - smoothstep(track.y + 0.05, track.y + 0.25, p.x));
	col = mix(col, col * 0.62, between * 0.7);
	// The near floor falls into shadow, under the caption.
	col *= mix(1.0, 0.4, smoothstep(1.4, 3.8, world.z));
	// Far away the stones average out instead of shimmering.
	float far = smoothstep(0.35, 1.2, fwidth(p.x) * 26.0);
	ALBEDO = mix(col, earth * 2.6 + 0.02, far * 0.8);
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
}
