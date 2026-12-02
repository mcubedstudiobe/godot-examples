shader_type spatial;
#include "res://noise.gdshaderinc"
// Knitted wool for the traveller's hat and scarf: ribs along the stitches, and a dusting of frost that melts as the traveller warms.

uniform vec3 wool : source_color = vec3(0.1, 0.55, 0.62);
uniform vec3 stripe : source_color = vec3(0.92, 0.95, 1.0);
uniform float stripes = 0.0;
uniform float frost = 0.0;

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float rib = 0.5 + 0.5 * sin(UV.x * 140.0);
	vec3 col = wool * (0.8 + 0.3 * rib);
	col = mix(col, stripe, stripes * smoothstep(0.45, 0.55, fract(UV.y * 3.0)));
	float rime = smoothstep(0.55, 0.8, fbm(local.xz * 9.0 + local.y * 6.0)) * frost;
	col = mix(col, vec3(0.88, 0.95, 1.0), rime);
	ALBEDO = col;
	ROUGHNESS = mix(0.95, 0.45, rime);
	EMISSION = vec3(0.35, 0.5, 0.7) * rime * 0.18;
}
