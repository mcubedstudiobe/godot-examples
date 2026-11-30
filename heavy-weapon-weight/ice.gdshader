shader_type spatial;
// Glossy ice with depth, for the lake and for the tiles on it. The colour comes from three
// layers of veins and bubbles seen through the surface at a slant (a cheap parallax), so the ice
// looks thick and changes as the camera moves; the shine comes from a very low roughness that
// reflects the sky and the plushes. The tile's impact is in here too: a crater where the hammer
// lands and a network of cracks that spread out from it as `crack` goes from 0 to 1.

uniform vec4 shallow : source_color = vec4(0.42, 0.78, 0.9, 1.0);
uniform vec4 deep : source_color = vec4(0.02, 0.13, 0.27, 1.0);
uniform float pattern_scale = 0.55;
uniform float depth_amount = 0.32;
uniform float gloss_rough = 0.06;
uniform float glow_amount = 0.05;
uniform float seed = 0.0;
// A tile is a slab: its edge, in metres from its middle, frosts over. 0 for the open lake.
uniform float tile_half = 0.0;

// The impact: where it landed on the tile (metres from its middle, with x flipped by crack_mirror so
// a tile on the left and one on the right crack the same way), how far the cracks have spread and
// the crater.
uniform vec2 hit_point = vec2(0.0);
uniform float crack_mirror = 1.0;
uniform float crack : hint_range(0.0, 1.0) = 0.0;
uniform float crack_reach = 0.8;
uniform float dent : hint_range(0.0, 1.0) = 0.0;

varying vec3 world_pos;
varying vec3 local_pos;

// Hashes without sin(): sin() of a big number, multiplied up, differs in its last bits between the
// ways the compiler can add the same cell's coordinates, and that shows as seams along the grid.
float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
			mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return v;
}

// Distances to the nearest and second nearest point of a jittered grid. Their difference is small
// along the lines between cells: those lines are the cracks.
vec2 cells(vec2 p) {
	vec2 ip = floor(p);
	vec2 fp = fract(p);
	float f1 = 8.0;
	float f2 = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			float d = length(g + hash22(ip + g) - fp);
			if (d < f1) {
				f2 = f1;
				f1 = d;
			} else if (d < f2) {
				f2 = d;
			}
		}
	}
	return vec2(f1, f2);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local_pos = VERTEX;
}

void fragment() {
	vec2 pos = world_pos.xz + vec2(seed * 13.7, seed * 5.1);
	vec3 view_world = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec2 slant = view_world.xz / max(view_world.y, 0.25);
	// The ice's thickness changes slowly, so some of it is pale and some deep.
	float thick = fbm(pos * pattern_scale * 0.6);
	vec3 colour = mix(shallow.rgb, deep.rgb, smoothstep(0.3, 0.75, thick));
	// Two layers of old frost fractures at different depths, seen through the surface at a slant.
	float veins = 0.0;
	for (int i = 0; i < 2; i++) {
		float k = float(i + 1) / 2.0;
		vec2 q = (pos - slant * depth_amount * k) * pattern_scale * (0.9 + 1.1 * float(i));
		vec2 warp = (vec2(fbm(q * 0.8), fbm(q * 0.8 + 5.2)) - 0.5) * 0.9;
		vec2 c = cells(q + warp);
		veins += (1.0 - smoothstep(0.0, 0.12 + 0.05 * k, c.y - c.x)) * (0.5 - 0.3 * k);
	}
	veins = clamp(veins, 0.0, 1.0);
	colour = mix(colour, vec3(0.6, 0.8, 0.95), veins * 0.1);
	colour *= 1.0 - 0.22 * smoothstep(0.3, 0.8, fbm(pos * pattern_scale * 1.7 + slant * depth_amount));
	float rough = gloss_rough + veins * 0.05;
	if (tile_half <= 0.0) {
		// Near the camera the open lake frosts over and goes quiet, so what stands on it pops.
		float near = smoothstep(11.0, 3.5, length(VIEW));
		vec3 frost = vec3(0.3, 0.46, 0.66);
		colour = mix(colour, frost, near * 0.32);
		rough = mix(rough, 0.22, near * 0.6);
	}

	// Cracks, spreading from the impact.
	vec2 cp = vec2(local_pos.x * crack_mirror, local_pos.z);
	vec2 d = cp - hit_point;
	float r = length(d);
	if (crack > 0.001 || dent > 0.001) {
		float reach = crack * crack_reach;
		float wobble = (fbm(cp * 6.0 + 3.1) - 0.5) * 0.16;
		float inside = smoothstep(reach, reach * 0.8, r + wobble);
		// A network of cells, bent a little so the cracks zigzag.
		vec2 warp = (vec2(fbm(cp * 4.0), fbm(cp * 4.0 + 7.7)) - 0.5) * 0.7;
		vec2 coarse = cells(cp * 3.4 + warp);
		float edge = coarse.y - coarse.x;
		float web = (1.0 - smoothstep(0.0, 0.085 - 0.035 * r, edge));
		vec2 fine = cells(cp * 9.0 + warp * 2.0);
		float web_fine = (1.0 - smoothstep(0.0, 0.07, fine.y - fine.x)) * smoothstep(reach * 0.55, 0.0, r);
		// Long cracks straight out from the impact.
		float turn = atan(d.y, d.x) + (fbm(vec2(r * 7.0, 3.3)) - 0.5) * 0.5;
		float rays = 13.0;
		float along = turn / 6.2831853 * rays + 0.5;
		float ray_id = floor(along);
		float ray_gap = abs(fract(along) - 0.5) * r * 6.2831853 / rays;
		float ray_len = reach * (0.6 + 0.4 * hash21(vec2(ray_id, 4.0)));
		float ray = (1.0 - smoothstep(0.0, 0.016 + 0.01 * (1.0 - r / max(ray_len, 0.01)), ray_gap)) * smoothstep(ray_len, ray_len * 0.85, r);
		float line = clamp(max(max(web * 0.9, web_fine * 0.8), ray), 0.0, 1.0) * inside;
		float core = clamp(line * 1.5 - 0.35, 0.0, 1.0);
		colour = mix(colour, vec3(0.8, 0.94, 1.0), line * 0.65);
		colour = mix(colour, vec3(0.01, 0.05, 0.12), core * 0.85);
		rough = mix(rough, 0.5, line * 0.7);
		// The crater: crushed white ice thrown out round the spot the hammer landed.
		float lumps = fbm(cp * 16.0 + 2.0);
		float crush = smoothstep(0.34, 0.12, r + (lumps - 0.5) * 0.18) * dent;
		colour = mix(colour, vec3(0.86, 0.95, 1.0) * (0.8 + 0.4 * lumps), crush * 0.9);
		colour = mix(colour, vec3(0.02, 0.08, 0.16), smoothstep(0.13, 0.04, r) * dent * 0.7);
		rough = mix(rough, 0.8, crush);
	}
	if (tile_half > 0.0) {
		float edge = max(abs(local_pos.x), abs(local_pos.z)) / tile_half;
		float frost = smoothstep(0.86, 1.0, edge);
		colour = mix(colour, vec3(0.9, 0.97, 1.0), frost * 0.75);
		rough = mix(rough, 0.45, frost);
	}
	ALBEDO = colour;
	ROUGHNESS = rough;
	SPECULAR = 0.9;
	EMISSION = shallow.rgb * glow_amount * (1.0 - 0.5 * smoothstep(0.3, 0.8, thick));
}
