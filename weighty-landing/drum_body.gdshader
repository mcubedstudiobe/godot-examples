shader_type spatial;
#include "res://noise.gdshaderinc"
// The shell of a toy drum: glossy red lacquer with a cream zigzag cord laced between two bands.
// UV.x goes round the drum and UV.y up it.

uniform vec3 lacquer : source_color = vec3(0.78, 0.08, 0.07);
uniform vec3 cord : source_color = vec3(0.96, 0.9, 0.74);
uniform float laces = 14.0;
varying vec2 uv_shell;

void vertex() {
	uv_shell = UV;
}

float line(float d, float width) {
	float w = fwidth(d) + 0.0001;
	return 1.0 - smoothstep(width - w, width + w, abs(d));
}

void fragment() {
	float v = 1.0 - uv_shell.y;
	float zig = abs(fract(uv_shell.x * laces) * 2.0 - 1.0);
	float band = smoothstep(0.1, 0.13, v) * smoothstep(0.9, 0.87, v);
	float lace = max(line(v - 0.12 - zig * 0.76, 0.028), line(v - 0.88 + zig * 0.76, 0.028)) * band;
	float lacing = lace;
	vec3 col = lacquer * (0.9 + 0.2 * fbm(uv_shell * vec2(30.0, 6.0)));
	// Darker bands under the hoops.
	col *= 1.0 - 0.45 * (smoothstep(0.1, 0.0, v) + smoothstep(0.9, 1.0, v));
	col = mix(col, cord, lacing);
	ALBEDO = col;
	ROUGHNESS = mix(0.22, 0.6, lacing);
	SPECULAR = 0.7;
	CLEARCOAT = 0.8 * (1.0 - lacing);
	CLEARCOAT_ROUGHNESS = 0.12;
}
