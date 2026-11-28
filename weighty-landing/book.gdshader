shader_type spatial;
#include "res://noise.gdshaderinc"
// A hardback book lying flat with its spine to the viewer: cloth cover with gold bands and a plain
// label (no words), cream page edges at the ends. Everything comes from the box's own position.

uniform vec3 cloth : source_color = vec3(0.45, 0.07, 0.1);
uniform vec3 gold : source_color = vec3(0.9, 0.7, 0.3);
uniform vec3 half_size = vec3(1.0, 0.18, 0.7);
uniform float seed = 0.0;
uniform int emblem = 0;
varying vec3 opos;
varying vec3 onrm;

void vertex() {
	opos = VERTEX;
	onrm = NORMAL;
}

float rect(vec2 p, vec2 half_extent) {
	vec2 d = abs(p) - half_extent;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

void fragment() {
	vec3 n = normalize(onrm);
	float weave = vnoise(opos.xy * 90.0 + seed) * 0.5 + vnoise(opos.xz * 90.0) * 0.5;
	vec3 col = cloth * (0.82 + 0.3 * weave);
	float rough = 0.78;
	float spec = 0.25;
	float side_end = smoothstep(0.5, 0.8, abs(n.x));
	float front = smoothstep(0.5, 0.8, n.z);
	float lip = half_size.y * 0.28;
	// Page edges on the two ends, between the covers.
	float inside = smoothstep(half_size.y - lip, half_size.y - lip - 0.012, abs(opos.y));
	float lines = 0.5 + 0.5 * sin(opos.y * 520.0 + vnoise(opos.zy * 6.0) * 2.0);
	vec3 pages = vec3(0.93, 0.88, 0.76) * (0.82 + 0.16 * lines);
	col = mix(col, pages, side_end * inside);
	rough = mix(rough, 0.9, side_end * inside);
	// The spine: a gold band at each end, a label in the middle and a small mark on it.
	vec2 sp = vec2(opos.x / half_size.x, opos.y / half_size.y);
	float band_a = smoothstep(0.02, 0.0, abs(abs(sp.x) - 0.82) - 0.035);
	float band_b = smoothstep(0.02, 0.0, abs(abs(sp.x) - 0.7) - 0.012);
	float label = smoothstep(0.015, 0.0, rect(vec2(sp.x - 0.08, sp.y), vec2(0.34, 0.62)));
	float mark = 0.0;
	if (emblem == 0) mark = smoothstep(0.02, 0.0, length(vec2((sp.x - 0.08) * 0.55, sp.y)) - 0.28);
	else if (emblem == 1) mark = smoothstep(0.02, 0.0, abs(rect(vec2(sp.x - 0.08, sp.y), vec2(0.2, 0.36))) - 0.07);
	else mark = smoothstep(0.02, 0.0, rect(vec2(sp.x - 0.08, sp.y * 1.6), vec2(0.24, 0.1)));
	float gilt = max(max(band_a, band_b), mark * 0.85) * front;
	col = mix(col, vec3(0.9, 0.82, 0.62), label * front * 0.9);
	col = mix(col, gold * (0.85 + 0.3 * weave), gilt);
	// Dark, worn corners of the spine.
	float shade = 1.0 - 0.3 * smoothstep(0.85, 1.0, abs(sp.y));
	col *= shade;
	// The top cover: a gold frame inside the edge.
	float top = smoothstep(0.6, 0.85, n.y);
	vec2 tp = vec2(opos.x / half_size.x, opos.z / half_size.z);
	float frame = smoothstep(0.02, 0.0, abs(rect(tp, vec2(0.86, 0.8))) - 0.012);
	col = mix(col, gold * 0.9, frame * top * 0.8);
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
