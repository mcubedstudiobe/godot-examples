shader_type spatial;
render_mode diffuse_burley;
#include "res://noise.gdshaderinc"
// Dressed stone for the shrine: courses of blocks with dark mortar lines, each block a little different, a darker base course, moss creeping up from the
// ground and along the top edges, and chipped, worn edges. The courses are counted in the world's height so every piece of the shrine lines up with its
// neighbours; the blocks run along the face being drawn. `half_size` is half the mesh's size, for the worn edges.

uniform vec3 base : source_color = vec3(0.64, 0.6, 0.66);
uniform vec3 base_course : source_color = vec3(0.4, 0.37, 0.45);
uniform vec3 mortar : source_color = vec3(0.3, 0.26, 0.32);
uniform vec3 moss : source_color = vec3(0.42, 0.53, 0.24);
uniform vec3 half_size = vec3(0.5);
uniform float course_height = 0.17;
uniform float block_length = 0.42;
uniform float base_course_top = 0.2;

varying vec3 spot;
varying vec3 world_spot;
varying vec3 face;

void vertex() {
	spot = VERTEX;
	world_spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = abs(NORMAL);
}

void fragment() {
	// The two axes along the face, and the half-extents of the box along them.
	vec2 along;
	vec2 half_face;
	if (face.y > 0.5) {
		along = spot.xz;
		half_face = half_size.xz;
	} else if (face.x > 0.5) {
		along = vec2(spot.z, 0.0);
		half_face = vec2(half_size.z, half_size.y);
	} else {
		along = vec2(spot.x, 0.0);
		half_face = vec2(half_size.x, half_size.y);
	}
	float row_coord;
	float run_coord;
	if (face.y > 0.5) {
		// A top face: flagstones, courses running along z.
		row_coord = along.y;
		run_coord = along.x;
	} else {
		row_coord = world_spot.y;
		run_coord = along.x;
	}
	float row = floor(row_coord / course_height);
	float run = run_coord / block_length + 0.5 * mod(row, 2.0) + 0.37 * hash21(vec2(row, 3.0));
	float block = floor(run);
	vec2 in_block = vec2(fract(run), fract(row_coord / course_height));
	float line = min(min(in_block.x, 1.0 - in_block.x) * block_length, min(in_block.y, 1.0 - in_block.y) * course_height);
	float joint = 1.0 - smoothstep(0.008, 0.018, line);
	// Each block its own tone, with speckle and a soft blotch across it.
	float tone = hash21(vec2(block, row));
	float speck = fbm(world_spot.xy * 14.0 + world_spot.zz * 11.0);
	float blotch = fbm(world_spot.xz * 3.0 + world_spot.y * 4.0);
	vec3 col = base * (0.82 + 0.3 * tone) * (0.88 + 0.22 * speck) * (0.94 + 0.1 * blotch);
	// The darker base course, a soft line above it.
	float low = 1.0 - smoothstep(base_course_top - 0.03, base_course_top + 0.03, world_spot.y);
	col = mix(col, base_course * (0.85 + 0.3 * tone), low);
	// Worn edges: darker and rougher right at the corners of the box.
	float across = face.y > 0.5 ? half_face.y - abs(along.y) : half_size.y - abs(spot.y);
	float worn = 1.0 - smoothstep(0.0, 0.05, min(half_face.x - abs(along.x), across));
	col *= 1.0 - 0.22 * worn * (0.4 + 0.6 * speck);
	col = mix(col, mortar, joint * 0.85);
	// Moss: thick at the foot of the wall, patchy higher up, in the joints and on the top faces.
	float foot = 1.0 - smoothstep(0.05, 0.5, world_spot.y);
	float patch = smoothstep(0.5, 0.72, fbm(world_spot.xz * 5.0 + world_spot.y * 6.0 + 4.0));
	float moss_amount = clamp(foot * (0.35 + 0.65 * patch) + 0.55 * step(0.5, face.y) * patch + 0.35 * joint * foot, 0.0, 0.85);
	col = mix(col, moss * (0.85 + 0.3 * speck), moss_amount);
	ALBEDO = col;
	ROUGHNESS = mix(0.92, 1.0, worn);
	SPECULAR = 0.12;
}
