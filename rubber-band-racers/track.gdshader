shader_type spatial;
render_mode cull_back, fog_disabled;
#include "res://noise.gdshaderinc"
// The road: a firm, dark, slightly wet packed-sand strip with fine tyre grooves along the four lanes, a painted kerb down both
// edges, and a wooden boardwalk laid over the middle of the finish straight.
// UV x runs across the ribbon (0 on the left of the way of travel, 1 on the right), UV y is the distance along the loop in metres.

uniform float half_width = 5.6;
uniform float kerb_width = 0.7;
uniform float boardwalk_half = 60.0;
uniform float lap = 480.0;
uniform float lane_width = 2.6;

uniform vec3 road_dark : source_color = vec3(0.53, 0.43, 0.32);
uniform vec3 road_light : source_color = vec3(0.68, 0.55, 0.40);
uniform vec3 kerb_white : source_color = vec3(0.96, 0.93, 0.86);
uniform vec3 kerb_paint : source_color = vec3(0.92, 0.28, 0.2);
uniform vec3 plank : source_color = vec3(0.62, 0.43, 0.26);
uniform vec3 plank_beam : source_color = vec3(0.34, 0.2, 0.1);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// 1 where x is below the edge, 0 above it, with a soft step one pixel wide so edges stay crisp but never crawl.
float edge_below(float x, float edge, float px) {
	return clamp((edge - x) / max(px, 0.0001) + 0.5, 0.0, 1.0);
}

void fragment() {
	float lat = (0.5 - UV.x) * 2.0 * (half_width + kerb_width);
	float al = abs(lat);
	float along = UV.y;
	float px_lat = fwidth(lat) + 0.0001;
	float px_along = fwidth(along) + 0.0001;
	// How close to the camera the road is: fine detail fades out into a flat tone with distance, so it never shimmers.
	float dist_k = length(VERTEX);
	float near_k = 1.0 - smoothstep(18.0, 70.0, dist_k);
	float fine_k = 1.0 - smoothstep(6.0, 28.0, dist_k);

	// ---- the packed sand: dark and firm, with slow tone patches, a fine grain and a few damp, glossier places ----
	float tone = fbm(wpos.xz * 0.22);
	float grain = vnoise(wpos.xz * 14.0) * 0.6 + vnoise(wpos.xz * 41.0) * 0.4;
	vec3 road = mix(road_dark, road_light, clamp(tone * 1.1 + (grain - 0.5) * 0.35 * near_k, 0.0, 1.0));
	// Fine flecks: pale shell grit and dark pebbles scattered over the sand.
	road = mix(road, vec3(0.9, 0.82, 0.68), dots(wpos.xz * 14.0, 0.2) * 0.3 * fine_k);
	road = mix(road, vec3(0.28, 0.22, 0.16), dots(wpos.xz * 11.0 + 40.0, 0.2) * 0.28 * fine_k);
	float damp = smoothstep(0.45, 0.7, fbm(wpos.xz * 0.35 + 7.0));
	road *= 1.0 - 0.14 * damp;

	// Tyre grooves: each lane has two fine lines where the wheels run, wandering a little and breaking up here and there.
	float lane_q = fract(lat / lane_width) - 0.5;
	float lane_id = floor(lat / lane_width);
	float wobble = (vnoise(vec2(along * 0.31, lane_id * 5.0)) - 0.5) * 0.12;
	float lx = abs(lane_q * lane_width + wobble);
	float groove_d = abs(lx - 0.6);
	float groove_w = 0.045;
	float groove = edge_below(groove_d, groove_w, max(px_lat, 0.03));
	float ridge = edge_below(abs(lx - 0.6 - 0.11), 0.04, max(px_lat, 0.03));
	float broken = 0.55 + 0.45 * smoothstep(0.2, 0.55, vnoise(vec2(along * 0.4 + lane_id * 3.0, lx * 2.0 + 1.0)));
	float in_road = edge_below(al, half_width - 0.2, 0.05);
	road *= 1.0 - 0.34 * groove * broken * in_road * (1.0 - smoothstep(18.0, 42.0, dist_k));
	road *= 1.0 + 0.1 * ridge * broken * in_road * (1.0 - smoothstep(18.0, 42.0, dist_k));
	// The road darkens and firms toward the kerb, where the wheels have never rolled.
	road *= 1.0 - 0.18 * smoothstep(half_width - 0.9, half_width, al);

	// ---- the boardwalk over the middle of the finish straight: boards across, a heavy beam at each end ----
	float d = min(along, lap - along);
	float board_k = edge_below(d, boardwalk_half, max(fwidth(d), 0.06));
	float board_id = floor(along / 0.42);
	float board_f = fract(along / 0.42);
	float tone_b = hash21(vec2(board_id, 3.0));
	float seam = smoothstep(0.0, 0.06, board_f) * smoothstep(1.0, 0.94, board_f);
	float streak = vnoise(vec2(lat * 6.0, along * 0.9 + board_id));
	vec3 wood = plank * (0.82 + 0.28 * tone_b) * (0.92 + 0.16 * streak);
	wood *= 0.55 + 0.45 * mix(1.0, seam, near_k);
	float beam = edge_below(abs(d - (boardwalk_half - 0.3)), 0.3, max(fwidth(d), 0.06));
	vec3 beam_col = plank_beam * (0.9 + 0.2 * vnoise(vec2(lat * 5.0, d)));
	wood = mix(wood, beam_col, beam);
	// A dark shadow line where the boards end on the sand, so the seam reads as a step.
	float shade = edge_below(abs(d - boardwalk_half - 0.12), 0.12, max(fwidth(d), 0.05)) * (1.0 - board_k);
	road *= 1.0 - 0.45 * shade;
	vec3 deck = mix(road, wood, board_k * in_road);

	// ---- the kerb: painted blocks along the edge, a thin dark line on each side so it reads against sand and road ----
	float ku = clamp((al - half_width) / kerb_width, 0.0, 1.0);
	float block = floor(along / 1.2);
	float block_f = fract(along / 1.2);
	float alt = mod(block, 2.0);
	vec3 kerb = mix(kerb_white, kerb_paint, alt);
	float gap = smoothstep(0.0, 0.035, block_f) * smoothstep(1.0, 0.965, block_f);
	kerb *= 0.82 + 0.18 * mix(1.0, gap, near_k);
	kerb *= 1.0 - 0.14 * abs(ku - 0.5) * 2.0;
	float outline_in = 1.0 - smoothstep(0.0, 0.1, ku);
	float outline_out = smoothstep(0.88, 1.0, ku);
	kerb = mix(kerb, vec3(0.2, 0.13, 0.08), max(outline_in * 0.7, outline_out * 0.8));
	float kerb_k = 1.0 - edge_below(al, half_width, px_lat);

	vec3 col = mix(deck, kerb, kerb_k);
	float wet = mix(damp, 0.0, board_k) * (1.0 - kerb_k);
	ALBEDO = col;
	ROUGHNESS = mix(0.88, 0.62, wet) * mix(1.0, 0.9, board_k);
	SPECULAR = mix(0.2, 0.45, wet);
}
