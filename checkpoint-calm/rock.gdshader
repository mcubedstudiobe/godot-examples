shader_type spatial;
render_mode diffuse_burley;
#include "res://noise.gdshaderinc"
// Weathered rock: warm grey and sand in soft bands, darker in the cracks, with a little moss on the top faces. It is worked out in the mesh's own
// space when `in_mesh_space` is on (a rolling pebble keeps its markings as it turns) and in the world's space when it is off (a wall of several
// stones reads as one).

uniform vec3 base : source_color = vec3(0.66, 0.55, 0.49);
uniform vec3 dark : source_color = vec3(0.36, 0.29, 0.3);
uniform vec3 moss : source_color = vec3(0.46, 0.55, 0.24);
uniform float moss_amount = 0.5;
uniform bool in_mesh_space = false;

varying vec3 spot;
varying vec3 normal_world;

void vertex() {
	spot = in_mesh_space ? VERTEX : (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_world = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 q = spot.xz * 2.6 + vec2(spot.y * 1.7, 0.0);
	float blotch = fbm(q + spot.y * 3.0);
	float band = 0.5 + 0.5 * sin(spot.y * 9.0 + blotch * 5.0);
	float crack = smoothstep(0.46, 0.5, abs(fbm(q * 2.6 + 5.0) - 0.5) * 2.0 + 0.4);
	vec3 col = mix(dark, base, clamp(0.35 + 0.35 * band + 0.4 * blotch, 0.0, 1.0));
	col *= mix(0.78, 1.0, crack);
	float top = smoothstep(0.55, 0.9, normal_world.y);
	col = mix(col, moss, top * smoothstep(0.35, 0.6, blotch) * moss_amount);
	ALBEDO = col;
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
}
