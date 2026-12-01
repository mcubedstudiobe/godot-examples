shader_type spatial;
#include "res://noise.gdshaderinc"
// Painted stage timber. COLOR.r says which face of a rounded box this is (0 to 5: +x, -x, +y, -y, +z, -z). The top is bare
// planks worn smooth; the sides are painted, and the front carries stripes and a gold edge.

uniform vec3 wood_light : source_color = vec3(0.78, 0.52, 0.28);
uniform vec3 wood_dark : source_color = vec3(0.52, 0.31, 0.15);
uniform vec3 paint : source_color = vec3(0.7, 0.07, 0.1);
uniform vec3 paint_alt : source_color = vec3(0.95, 0.86, 0.66);
uniform vec3 gold : source_color = vec3(0.95, 0.7, 0.22);
uniform float stripe_count = 10.0;
uniform float planks = 6.0;
uniform float length_m = 6.0;
uniform float plank_scale = 1.0;
varying float face;

void vertex() {
	face = COLOR.r * 5.0;
}

void fragment() {
	vec3 col;
	float rough = 0.7;
	if (face > 1.5 && face < 2.5) {
		// The top: planks running along the ledge.
		float row = floor(UV.y * planks);
		float shift = hash21(vec2(row, 3.0)) * 4.0;
		vec2 p = vec2(UV.x * length_m * plank_scale + shift, UV.y * planks);
		float grain = fbm(vec2(p.x * 1.2, p.y * 18.0));
		float knot = smoothstep(0.62, 0.7, fbm(p * vec2(0.9, 5.0) + 11.0));
		float gap = smoothstep(0.0, 0.03, fract(UV.y * planks)) * smoothstep(1.0, 0.97, fract(UV.y * planks));
		col = mix(wood_dark, wood_light, grain * 0.8 + 0.2 * hash21(vec2(row, 9.0)));
		col *= 0.85 + 0.15 * (1.0 - knot);
		col *= 0.55 + 0.45 * gap;
		rough = 0.55;
	} else if (face > 3.5 && face < 4.5) {
		// The front: painted in stripes, with a gold edge and a cream kicker line.
		float s = floor(UV.x * stripe_count);
		col = mix(paint, paint_alt, mod(s, 2.0));
		float edge = smoothstep(0.06, 0.04, 1.0 - UV.y);
		float low = smoothstep(0.06, 0.04, UV.y);
		col = mix(col, gold, max(edge, low));
		col *= 0.9 + 0.1 * fbm(UV * vec2(40.0, 6.0));
		rough = 0.5;
	} else {
		col = paint * (0.9 + 0.1 * fbm(UV * 12.0));
		float edge = smoothstep(0.06, 0.04, 1.0 - UV.y);
		col = mix(col, gold, edge);
		rough = 0.55;
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
}
