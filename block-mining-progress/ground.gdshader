shader_type spatial;
#include "res://hash.gdshaderinc"
// The mine floor: packed earth with rounded pebbles and a few flat stones pressed into it, a darker bed of ballast between the
// rails. Read from the world position, so the plane needs no extra vertices: the lumps are drawn as a bump on the surface normal
// (round domes, lit from the lantern) and the colour changes softly, so the floor reads as earth at any distance and never as
// a mosaic of flat patches.

uniform vec3 earth : source_color = vec3(0.1, 0.074, 0.052);
uniform vec3 stone_a : source_color = vec3(0.19, 0.145, 0.105);
uniform vec3 stone_b : source_color = vec3(0.15, 0.135, 0.13);
// The rails' x range: the packed ballast between and a little beyond them.
uniform vec2 track = vec2(0.8, 1.6);
uniform float bump_strength = 1.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	return 0.5 * vnoise(p) + 0.3 * vnoise(p * 2.1 + 5.0) + 0.2 * vnoise(p * 4.3 + 11.0);
}

// One layer of round pebbles at `scale` cells per metre, one pebble in about each cell. Returns the dome height (0 off a pebble,
// 1 at its top) in x, a number for the pebble in y, and the direction away from its centre (z, w) scaled by the dome's slope.
vec4 pebbles(vec2 p, float scale, float presence) {
	// Warp the ground a little so the pebbles are lumpy, not perfect discs.
	p += 0.35 / scale * vec2(vnoise(p * scale * 1.7) - 0.5, vnoise(p * scale * 1.7 + 17.0) - 0.5);
	vec2 q = p * scale;
	vec2 base = floor(q);
	vec2 fr = fract(q);
	vec4 best = vec4(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = vec2(hash2(base + g + 3.1), hash2(base + g + 91.7));
			float id = hash2(base + g + 17.3);
			float radius = 0.2 + 0.26 * hash2(base + g + 55.0);
			vec2 d = fr - (g + 0.2 + 0.6 * o);
			float r = length(d) / radius;
			if (id < presence && r < 1.0) {
				float h = sqrt(1.0 - r * r);
				if (h > best.x) {
					best = vec4(h, id, d / (radius * max(h, 0.25)));
				}
			}
		}
	}
	return best;
}

void fragment() {
	vec2 p = world.xz;
	vec3 col = earth * (0.7 + 0.6 * fbm(p * 2.2)) * (0.85 + 0.3 * vnoise(p * 23.0));
	vec2 slope = vec2(0.0);
	// Gravel, then bigger rounded stones over it. Each pebble is a dome: shaded by the bump, a little lighter on top.
	vec4 g = pebbles(p, 46.0, 0.7);
	vec3 tint = mix(stone_a, stone_b, fract(g.y * 7.0)) * (0.7 + 0.5 * fract(g.y * 13.0));
	float own = smoothstep(0.0, 0.3, g.x);
	col = mix(col, tint * (0.5 + 0.5 * g.x), own * 0.75);
	slope += g.zw * own * 0.6;
	vec4 s = pebbles(p + 7.3, 6.5, 0.4);
	tint = mix(stone_a, stone_b, fract(s.y * 5.0)) * (0.75 + 0.35 * fract(s.y * 11.0));
	own = smoothstep(0.0, 0.3, s.x);
	// A big stone is round and soft: dark where it meets the earth, lighter on its crown.
	col = mix(col, tint * (0.45 + 0.6 * s.x), own * 0.85);
	slope = mix(slope, s.zw * 0.7, own);
	slope += 0.3 * vec2(vnoise(p * 5.0) - 0.5, vnoise(p * 5.0 + 9.0) - 0.5);
	// The slope also lights the surface by hand: stones lean towards the lantern, which hangs above the far side.
	col *= 1.0 + 0.35 * dot(slope, normalize(vec2(-0.3, -0.9)));
	// A darker, finer bed of ballast between the rails.
	float between = smoothstep(track.x - 0.25, track.x - 0.05, p.x) * (1.0 - smoothstep(track.y + 0.05, track.y + 0.25, p.x));
	col = mix(col, col * 0.7, between * 0.6);
	// The near floor falls into shadow, under the caption.
	col *= mix(1.0, 0.45, smoothstep(1.4, 3.8, world.z));
	// Far away the pebbles average out instead of shimmering, and the bump fades with them.
	float far = smoothstep(0.35, 1.2, fwidth(p.x) * 26.0);
	ALBEDO = mix(col, earth * 2.4 + 0.02, far * 0.8);
	vec2 bumped = slope * bump_strength * (1.0 - far);
	NORMAL_MAP = normalize(vec3(-bumped.x, -bumped.y, 1.0)) * 0.5 + 0.5;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
