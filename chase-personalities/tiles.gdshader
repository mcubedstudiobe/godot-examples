shader_type spatial;
#include "res://noise.gdshaderinc"
// Roof tiles: rows of terracotta in slightly different reds, laid in the roof's own space (UV.x along the ridge).

uniform vec3 tone : source_color = vec3(0.72, 0.31, 0.2);
uniform float rows = 14.0;
uniform float columns = 22.0;

void fragment() {
	float row = floor(UV.y * rows);
	float col = floor(UV.x * columns + row * 0.5);
	vec2 f = vec2(fract(UV.x * columns + row * 0.5), fract(UV.y * rows));
	float r = hash21(vec2(col, row));
	vec3 c = tone * (0.82 + 0.3 * r);
	float shadow = smoothstep(0.0, 0.3, f.y);
	float edge = smoothstep(0.0, 0.08, min(f.x, 1.0 - f.x));
	ALBEDO = c * (0.65 + 0.35 * shadow) * (0.8 + 0.2 * edge);
	ROUGHNESS = 0.75;
}
