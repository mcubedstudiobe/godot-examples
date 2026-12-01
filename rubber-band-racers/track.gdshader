shader_type spatial;
render_mode cull_back;
#include "res://noise.gdshaderinc"
// The track: packed, darker sand with a soft rolled line down the middle, and a wooden boardwalk on the finish straight.
// Vertex colour red marks the boardwalk (1) or the sand (0); UV x runs across the track (0 to 1), UV y along it in metres.

uniform vec3 sand_dark : source_color = vec3(0.70, 0.55, 0.36);
uniform vec3 sand_light : source_color = vec3(0.86, 0.72, 0.5);
uniform vec3 plank : source_color = vec3(0.62, 0.42, 0.24);
uniform vec3 beach : source_color = vec3(0.9, 0.78, 0.55);

varying float boards;
varying vec3 wpos;

void vertex() {
	boards = COLOR.r;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float across = UV.x;
	float along = UV.y;
	float grain = vnoise(wpos.xz * 9.0) * 0.5 + vnoise(wpos.xz * 31.0) * 0.5;
	float tone = fbm(wpos.xz * 0.35);
	vec3 packed_sand = mix(sand_dark, sand_light, clamp(tone * 0.9 + grain * 0.18, 0.0, 1.0));
	// Soft edges blend into the beach sand, a rolled darker band runs where the carts drive.
	float edge = smoothstep(0.0, 0.12, across) * smoothstep(1.0, 0.88, across);
	float roll = smoothstep(0.34, 0.5, across) * smoothstep(0.66, 0.5, across);
	packed_sand *= 1.0 - 0.07 * roll;
	packed_sand = mix(beach, packed_sand, edge);
	// Boards run across the track; each board has its own tone and a dark gap between neighbours.
	float board_id = floor(along / 0.42);
	float board_f = fract(along / 0.42);
	float tone_b = hash21(vec2(board_id, 3.0));
	float seam = smoothstep(0.0, 0.06, board_f) * smoothstep(1.0, 0.94, board_f);
	float streak = vnoise(vec2(across * 70.0, along * 0.9 + board_id));
	vec3 wood = plank * (0.8 + 0.3 * tone_b) * (0.9 + 0.2 * streak);
	wood *= 0.55 + 0.45 * seam;
	vec3 col = mix(packed_sand, wood, boards);
	ALBEDO = col;
	ROUGHNESS = mix(0.97, 0.72, boards);
	SPECULAR = mix(0.15, 0.3, boards);
}
