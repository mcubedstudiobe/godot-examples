shader_type spatial;
#include "res://noise.gdshaderinc"
// The roof deck: wide planks with dark gaps and a few worn patches, seen from a low lens, with a faint reflective sheen where it is wet from the cold.

uniform vec3 plank : source_color = vec3(0.17, 0.14, 0.15);
uniform vec3 plank_light : source_color = vec3(0.27, 0.22, 0.22);
uniform vec3 gap_colour : source_color = vec3(0.02, 0.02, 0.035);
uniform float plank_width = 0.42;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float x = world.x / plank_width;
	float id = floor(x);
	float f = fract(x);
	float seam = smoothstep(0.0, 0.035, f) * smoothstep(1.0, 0.965, f);
	// Boards are long: they break every few metres at their own offsets.
	float joint_row = floor((world.z + hash21(vec2(id, 4.0)) * 7.0) / 4.5);
	float jf = fract((world.z + hash21(vec2(id, 4.0)) * 7.0) / 4.5);
	float joint = smoothstep(0.0, 0.006, jf) * smoothstep(1.0, 0.994, jf);
	float tone = hash21(vec2(id, joint_row));
	float grain = fbm(vec2(world.x * 9.0, world.z * 0.7) + tone * 11.0);
	vec3 col = mix(plank, plank_light, tone * 0.7 + grain * 0.4);
	col = mix(gap_colour, col, seam * joint);
	float patch = smoothstep(0.55, 0.75, fbm(world.xz * 0.6 + 4.0));
	col *= 1.0 - 0.18 * patch;
	ALBEDO = col;
	ROUGHNESS = mix(0.75, 0.38, patch);
	SPECULAR = 0.5;
}
