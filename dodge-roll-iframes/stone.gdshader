shader_type spatial;
#include "res://noise.gdshaderinc"
// Mossy temple stone, drawn from the world position so every wall, floor and pillar lines up: blocks in
// courses with dark mortar, a different tone for each block, wear along the edges, moss that gathers low
// and in the cracks, and (for a wall) a band of carved glyphs. Nothing here is a texture.

uniform vec3 stone_a : source_color = vec3(0.62, 0.56, 0.43);
uniform vec3 stone_b : source_color = vec3(0.42, 0.4, 0.34);
uniform vec3 moss_colour : source_color = vec3(0.22, 0.38, 0.12);
uniform vec3 mortar_colour : source_color = vec3(0.1, 0.09, 0.07);
uniform float moss_amount = 0.5;
uniform vec2 block_size = vec2(1.1, 0.55);
uniform float floor_tile = 1.3;
uniform float glyph_low = 0.0;
uniform float glyph_high = 0.0;
uniform float emission_amount = 0.0;

varying vec3 wpos;
varying vec3 wnor;

float edge_dist(vec2 f) {
	vec2 d = min(f, 1.0 - f);
	return min(d.x, d.y);
}

// A glyph cell: a few thin bars chosen by the cell's hash, as if chiselled in.
float glyph(vec2 uv) {
	vec2 cell = floor(uv);
	vec2 f = fract(uv) - 0.5;
	float h = hash21(cell + 4.0);
	float bars = 0.0;
	bars += step(abs(f.y - (h - 0.5) * 0.5), 0.045) * step(abs(f.x), 0.3);
	bars += step(abs(f.x - (hash21(cell + 9.0) - 0.5) * 0.5), 0.045) * step(abs(f.y), 0.3);
	float ring = smoothstep(0.03, 0.0, abs(length(f) - 0.22)) * step(0.55, hash21(cell + 2.0));
	return clamp(bars * step(0.25, hash21(cell + 7.0)) + ring, 0.0, 1.0);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnor = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(wnor);
	vec2 uv;
	vec2 size = block_size;
	bool top = n.y > 0.6;
	if (top) {
		uv = wpos.xz / floor_tile;
		size = vec2(1.0);
	} else if (n.x > n.z) {
		uv = vec2(wpos.z / size.x, wpos.y / size.y);
	} else {
		uv = vec2(wpos.x / size.x, wpos.y / size.y);
	}
	float row = floor(uv.y);
	if (!top) {
		uv.x += hash21(vec2(row, 3.0)) * 3.0;
	}
	vec2 cell = floor(uv);
	vec2 f = fract(uv);
	float id = hash21(cell + 11.0);
	float e = edge_dist(f);
	float mortar = 1.0 - smoothstep(0.015, 0.05, e);
	float bevel = smoothstep(0.05, 0.14, e);
	vec3 base = mix(stone_b, stone_a, id);
	float grain = fbm(wpos.xy * 7.0 + wpos.zz * 5.0);
	base *= 0.78 + 0.4 * grain;
	base *= 0.85 + 0.15 * bevel;
	// Moss: thick near the floor and in the mortar, patchy higher up.
	float low = top ? 0.35 : (1.0 - smoothstep(0.0, 1.7, wpos.y));
	float patch = fbm(wpos.xy * 1.6 + wpos.zz * 1.3 + 3.0);
	float m = smoothstep(0.52, 0.78, patch + 0.35 * low + 0.3 * mortar + (moss_amount - 0.5)) * (0.55 + 0.45 * moss_amount * 2.0);
	m = clamp(m, 0.0, 1.0);
	vec3 col = mix(base, moss_colour * (0.7 + 0.5 * grain), m);
	col = mix(col, mortar_colour, mortar * (1.0 - m * 0.6));
	// Carved glyphs in a band along a wall.
	if (!top && glyph_high > glyph_low) {
		float inband = step(glyph_low, wpos.y) * step(wpos.y, glyph_high);
		float along = (n.x > n.z) ? wpos.z : wpos.x;
		float g = glyph(vec2(along / 0.42, (wpos.y - glyph_low) / 0.42)) * inband;
		col = mix(col, mortar_colour * 0.8, g * 0.85);
		col = mix(col, stone_a * 0.5, inband * (1.0 - g) * 0.35);
	}
	ALBEDO = col;
	ROUGHNESS = mix(0.88, 1.0, m);
	SPECULAR = 0.2 * (1.0 - m);
	EMISSION = col * emission_amount;
}
