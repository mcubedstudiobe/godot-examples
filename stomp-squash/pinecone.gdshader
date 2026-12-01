shader_type spatial;
#include "res://noise.gdshaderinc"
// A pinecone helmet: rows of overlapping woody scales, each one a rounded tip that is darker where the scale above it
// shades it. The mesh is a lathe, so UV.x runs round the helmet and UV.y up it.

uniform vec3 base_colour : source_color = vec3(0.34, 0.2, 0.1);
uniform vec3 tip_colour : source_color = vec3(0.7, 0.45, 0.22);
uniform vec3 rim_colour : source_color = vec3(1.0, 0.72, 0.4);
uniform float rows = 9.0;
uniform float columns = 11.0;
uniform float lift = 0.0;

void fragment() {
	float row = floor(UV.y * rows);
	float stagger = mod(row, 2.0) * 0.5;
	vec2 cell = vec2(UV.x * columns + stagger, UV.y * rows);
	vec2 id = vec2(floor(cell.x), floor(cell.y));
	vec2 f = fract(cell);
	// Each scale is a rounded diamond: narrow at the bottom, round at the tip (the top of its cell).
	float width = 0.5 - abs(f.x - 0.5);
	float edge = smoothstep(0.0, 0.12, width + (f.y - 0.5) * 0.55);
	float tip = smoothstep(0.35, 1.0, f.y);
	float shade = 0.55 + 0.45 * smoothstep(0.0, 0.55, f.y);
	float variety = hash21(id + 4.2);
	vec3 col = mix(base_colour, tip_colour, tip * (0.45 + 0.4 * variety));
	col *= shade * (0.82 + 0.3 * variety) * (0.7 + 0.3 * edge);
	// A dark seam between scales.
	float seam = 1.0 - smoothstep(0.0, 0.07, width) ;
	col = mix(col, base_colour * 0.3, seam * 0.7);
	col = mix(col, min(col * 1.45 + vec3(0.07, 0.04, 0.0), vec3(1.0)), lift);
	ALBEDO = col;
	ROUGHNESS = 0.75;
	SPECULAR = 0.3;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	EMISSION = rim_colour * rim * (0.45 + 0.7 * lift) + col * 0.06;
}
