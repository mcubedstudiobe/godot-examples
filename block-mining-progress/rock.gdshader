shader_type spatial;
#include "res://hash.gdshaderinc"
// A rounded rock that shows its damage. The mining lesson's shader: `progress` runs from 0 to 1 while the button is held, and
// the rock draws fractures from it. Fractures start at `impact`, where the pick lands, and spread outward; each one first
// appears as a hairline, then widens and darkens as `progress` climbs past its own start, and the deepest ones glow faintly
// warm from inside. The cracks are drawn here, never stamped on as a texture: they are the edges between the cells of a
// jittered 3D cell pattern, so they wander the way real fractures do and always follow the rock's own surface.

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec3 impact = vec3(0.0, 0.45, 0.5);
uniform float seed = 0.0;
uniform float hit = 0.0;
uniform vec3 stone_dark : source_color = vec3(0.2, 0.22, 0.3);
uniform vec3 stone_light : source_color = vec3(0.52, 0.54, 0.63);
uniform vec3 stone_warm : source_color = vec3(0.55, 0.47, 0.42);
uniform vec3 crack_glow : source_color = vec3(1.0, 0.5, 0.14);
uniform vec3 rim_colour : source_color = vec3(0.45, 0.7, 1.0);

varying vec3 pos;

void vertex() {
	pos = VERTEX;
}

vec3 cell_hash(vec3 c) {
	return hash33(c);
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(cell_hash(i).x, cell_hash(i + vec3(1, 0, 0)).x, f.x), mix(cell_hash(i + vec3(0, 1, 0)).x, cell_hash(i + vec3(1, 1, 0)).x, f.x), f.y);
	float b = mix(mix(cell_hash(i + vec3(0, 0, 1)).x, cell_hash(i + vec3(1, 0, 1)).x, f.x), mix(cell_hash(i + vec3(0, 1, 1)).x, cell_hash(i + vec3(1, 1, 1)).x, f.x), f.y);
	return mix(a, b, f.z);
}

float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec3(11.3, 5.7, 8.1);
		a *= 0.5;
	}
	return v;
}

// The nearest two feature points of a jittered cell pattern at scale `s`. Returns the distance to the fracture between them in
// metres (x), the progress at which that fracture first appears (y) and a random number for it (z).
vec3 fracture(vec3 p, float s, float lag) {
	vec3 w = (vec3(vnoise(p * 8.0), vnoise(p * 8.0 + 31.4), vnoise(p * 8.0 + 17.7)) - 0.5) * 0.09
			+ (vec3(vnoise(p * 21.0 + 3.1), vnoise(p * 21.0 + 41.0), vnoise(p * 21.0 + 9.5)) - 0.5) * 0.03;
	vec3 q = (p + w) * s + vec3(seed * 3.7, seed * 1.3, seed * 2.9);
	vec3 base = floor(q);
	vec3 fr = fract(q);
	float f1 = 9.0;
	float f2 = 9.0;
	vec3 c1 = vec3(0.0);
	vec3 c2 = vec3(0.0);
	vec3 p1 = vec3(0.0);
	vec3 p2 = vec3(0.0);
	for (int k = -1; k <= 1; k++) {
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec3 g = vec3(float(i), float(j), float(k));
				vec3 o = cell_hash(base + g);
				vec3 d = g + o - fr;
				float dd = dot(d, d);
				if (dd < f1) {
					f2 = f1;
					c2 = c1;
					p2 = p1;
					f1 = dd;
					c1 = base + g;
					p1 = (base + g + o - vec3(seed * 3.7, seed * 1.3, seed * 2.9)) / s;
				} else if (dd < f2) {
					f2 = dd;
					c2 = base + g;
					p2 = (base + g + o - vec3(seed * 3.7, seed * 1.3, seed * 2.9)) / s;
				}
			}
		}
	}
	float edge = (sqrt(f2) - sqrt(f1)) * 0.5 / s;
	float reach = length((p1 + p2) * 0.5 - impact);
	float rnd = cell_hash(c1 + c2).x;
	float birth = 0.02 + lag + 0.28 * clamp(reach / 0.9, 0.0, 1.0) + 0.1 * rnd;
	return vec3(edge, birth, rnd);
}

void fragment() {
	vec3 p = pos;
	float n1 = fbm(p * 3.0 + seed);
	float n2 = fbm(p * 11.0 + 5.0);
	vec3 col = mix(stone_dark, stone_light, smoothstep(0.25, 0.75, n1));
	col = mix(col, stone_warm, smoothstep(0.55, 0.85, fbm(p * 2.0 + 9.0 + seed)) * 0.4);
	float strata = 0.5 + 0.5 * sin((p.y + 0.35 * n1) * 17.0 + 2.5 * fbm(p * 2.2));
	col *= 0.9 + 0.14 * strata;
	col *= 0.94 + 0.16 * n2;
	// Pale mineral flecks that catch the light: soft round dots, one at most per cell, never a square.
	vec3 fleck_at = p * 60.0;
	vec3 fleck_cell = floor(fleck_at);
	vec3 fleck_centre = fleck_cell + 0.2 + 0.6 * hash33(fleck_cell + 3.0);
	float speck = step(0.93, hash3(fleck_cell + 7.0)) * smoothstep(0.34, 0.08, length(fleck_at - fleck_centre));
	col = mix(col, vec3(0.78, 0.82, 0.92), speck * 0.55);

	// The fractures: a coarse set that spreads from the impact, then a fine set that follows it.
	float width_cut = 0.0;
	float deep = 0.0;
	float lip = 0.0;
	float shade = 1.0;
	for (int layer = 0; layer < 2; layer++) {
		vec3 f = fracture(p, layer == 0 ? 2.3 : 5.2, layer == 0 ? 0.0 : 0.3);
		float edge = f.x;
		float grown = clamp((progress - f.y) / 0.6, 0.0, 1.0);
		float seen = smoothstep(0.0, 0.03, progress - f.y);
		float w = mix(0.011, layer == 0 ? 0.017 : 0.008, grown) * seen;
		float aa = fwidth(edge) * 0.8 + 0.0006;
		float line = (1.0 - smoothstep(w - aa, w + aa, edge)) * seen;
		float core = (1.0 - smoothstep(w * 0.2, w * 0.7, edge)) * seen;
		width_cut = max(width_cut, line);
		deep = max(deep, core * smoothstep(0.55, 1.0, grown) * (layer == 0 ? 1.0 : 0.6));
		lip = max(lip, (1.0 - smoothstep(w, w * 2.8 + aa, edge)) * seen * (1.0 - line));
		shade = min(shade, 1.0 - 0.14 * (1.0 - smoothstep(w, w * 3.0 + 0.003, edge)) * seen);
	}
	col *= shade;
	col += lip * (0.1 + 0.22 * hit) * vec3(1.0, 0.95, 0.85);
	col = mix(col, vec3(0.012, 0.01, 0.016), width_cut * 0.96);

	ALBEDO = col;
	ROUGHNESS = 0.62 - 0.2 * speck - 0.1 * lip;
	SPECULAR = 0.5;
	vec3 glow_out = crack_glow * deep * (0.05 + 0.2 * progress * progress);
	EMISSION = glow_out + rim_colour * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * 0.18;
}
