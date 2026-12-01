shader_type spatial;
#include "res://noise.gdshaderinc"
// The drum's shell: red lacquer with a band of cream triangles round the middle between two gold hoops. VERTEX.y is the
// height above the shell's own bottom (0 to 0.3 m), UV.x runs round it.

uniform vec3 red : source_color = vec3(0.7, 0.06, 0.09);
uniform vec3 cream : source_color = vec3(0.95, 0.86, 0.64);
uniform vec3 gold : source_color = vec3(0.95, 0.72, 0.25);
uniform float height = 0.3;
varying float local_y;

void vertex() {
	local_y = VERTEX.y;
}

void fragment() {
	float y = local_y / height;
	vec3 col = red * (0.92 + 0.08 * fbm(UV * vec2(30.0, 6.0)));
	// A row of triangles: cream, pointing up and down alternately.
	float cells = 18.0;
	float u = fract(UV.x * cells);
	float zig = abs(u - 0.5) * 2.0;
	float band = smoothstep(0.3, 0.32, y) * smoothstep(0.78, 0.76, y);
	float tri_up = step((y - 0.3) / 0.46, 1.0 - zig);
	float inside = band * tri_up;
	col = mix(col, cream, inside);
	float hoop = smoothstep(0.17, 0.15, y) + smoothstep(0.83, 0.85, y);
	col = mix(col, gold, clamp(hoop, 0.0, 1.0));
	ALBEDO = col;
	ROUGHNESS = mix(0.32, 0.4, hoop);
	METALLIC = clamp(hoop, 0.0, 1.0) * 0.6;
	SPECULAR = 0.55;
}
