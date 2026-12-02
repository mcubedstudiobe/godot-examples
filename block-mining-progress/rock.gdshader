shader_type spatial;
#include "res://hash.gdshaderinc"
// A rounded rock that shows its damage. The mining lesson's shader: `progress` runs from 0 to 1 while the button is held, and
// the rock draws fractures from it. A few long cracks start at `impact`, where the pick lands, and run across the surface,
// wandering as they go. As `progress` climbs each one lengthens and widens, forks in two places, and a set of finer cracks
// opens between them. Only the deepest part of the main cracks, near the strike, glows faintly warm from inside. The cracks are
// drawn here, never stamped on as a texture: each is a wandering line in polar coordinates round the impact point, so it always
// follows the rock's own surface and leaves the stone between them untouched.

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec3 impact = vec3(0.0, 0.45, 0.5);
uniform float seed = 0.0;
// The way the main cracks fan out from the impact, in the rock's own space: the mine points it at the player.
uniform vec3 fan = vec3(0.0, 0.0, 1.0);
uniform float hit = 0.0;
uniform vec3 stone_dark : source_color = vec3(0.3, 0.29, 0.32);
uniform vec3 stone_light : source_color = vec3(0.66, 0.64, 0.64);
uniform vec3 stone_warm : source_color = vec3(0.7, 0.58, 0.46);
uniform vec3 crack_glow : source_color = vec3(1.0, 0.5, 0.14);
uniform vec3 rim_colour : source_color = vec3(0.45, 0.7, 1.0);

varying vec3 pos;

void vertex() {
	pos = VERTEX;
}

vec3 cell_hash(vec3 c) {
	return hash33(c);
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(cell_hash(i).x, cell_hash(i + vec3(1, 0, 0)).x, f.x), mix(cell_hash(i + vec3(0, 1, 0)).x, cell_hash(i + vec3(1, 1, 0)).x, f.x), f.y);
	float b = mix(mix(cell_hash(i + vec3(0, 0, 1)).x, cell_hash(i + vec3(1, 0, 1)).x, f.x), mix(cell_hash(i + vec3(0, 1, 1)).x, cell_hash(i + vec3(1, 1, 1)).x, f.x), f.y);
	return mix(a, b, f.z);
}

float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec3(11.3, 5.7, 8.1);
		a *= 0.5;
	}
	return v;
}

// How many long cracks run from the strike, how many finer ones open later, and how far the longest reaches, in metres.
const int MAIN_CRACKS = 5;
const int FINE_CRACKS = 6;
const float TAU_ANGLE = 6.2831853;

float wrap_angle(float a) {
	return a - TAU_ANGLE * floor(a / TAU_ANGLE + 0.5);
}

// How far a crack has turned off its straight line after running `t` metres: a slow sway with a few sharper kinks on it.
float wander(float t, float k) {
	return (0.16 * sin(t * 9.0 + k * 2.1) + 0.1 * sin(t * 21.0 + k * 5.3) + 0.045 * sin(t * 47.0 + k * 1.7)) * min(t * 5.0, 1.0);
}

// One line of a crack, from `r0` metres out of the strike for `len` metres, leaving at `theta0` and bending by `bend` radians.
// Returns the distance in metres from the point (`r`, `a`) to the line's edge: negative inside the crack. It narrows to a point
// at its far end. `taper` is how far along the line the point is, 0 at the start and 1 at the tip.
float line_edge(float r, float a, float theta0, float bend, float r0, float k, float len, float half_width, out float taper) {
	float t = r - r0;
	taper = 1.0;
	if (len <= 0.002 || t < 0.0 || t > len) {
		return 1.0;
	}
	taper = t / len;
	float theta = theta0 + bend * (1.0 - exp(-t * 6.0)) + wander(t, k);
	float d = abs(wrap_angle(a - theta)) * max(r, 0.02);
	return d - half_width * pow(1.0 - taper, 0.75);
}

// One crack and its two forks. `reach` is how far the main line has run so far and `full` how far it will run at the most.
// Returns the nearest edge distance (x), how deep in the crack's core the point is (y, 0 to 1), and how near the strike (z).
vec3 crack(float r, float a, float theta0, float k, float reach, float full, float half_width, float fork_a, float fork_b) {
	float taper;
	float edge = line_edge(r, a, theta0, 0.0, 0.0, k, reach, half_width, taper);
	float core = 0.0;
	if (edge < 0.0) {
		core = clamp(-edge / (half_width * pow(1.0 - taper, 0.75) + 0.0005), 0.0, 1.0) * (1.0 - taper);
	}
	float near_strike = (edge < 0.0) ? 1.0 - taper : 0.0;
	for (int j = 0; j < 2; j++) {
		float r_fork = full * (j == 0 ? fork_a : fork_b);
		float side = (hash2(vec2(k, 3.0 + float(j))) > 0.5) ? 1.0 : -1.0;
		if (j == 1) {
			side = -side;
		}
		float run = (reach - r_fork) * (j == 0 ? 0.85 : 0.7);
		float angle_at_fork = theta0 + wander(r_fork, k);
		float bend = side * (j == 0 ? 0.55 : 0.75);
		float e = line_edge(r, a, angle_at_fork, bend, r_fork, k + 11.0 * float(j + 1), run, half_width * 0.7, taper);
		if (e < edge) {
			edge = e;
			core = 0.0;
			near_strike = 0.0;
		}
	}
	return vec3(edge, core, near_strike);
}

void fragment() {
	vec3 p = pos;
	float n1 = fbm(p * 3.0 + seed);
	float n2 = fbm(p * 11.0 + 5.0);
	vec3 col = mix(stone_dark, stone_light, smoothstep(0.25, 0.75, n1));
	col = mix(col, stone_warm, smoothstep(0.55, 0.85, fbm(p * 2.0 + 9.0 + seed)) * 0.4);
	float strata = 0.5 + 0.5 * sin((p.y + 0.35 * n1) * 17.0 + 2.5 * fbm(p * 2.2));
	col *= 0.9 + 0.14 * strata;
	col *= 0.94 + 0.16 * n2;
	// Pale mineral flecks that catch the light: soft round dots, one at most per cell, never a square.
	vec3 fleck_at = p * 60.0;
	vec3 fleck_cell = floor(fleck_at);
	vec3 fleck_centre = fleck_cell + 0.2 + 0.6 * hash33(fleck_cell + 3.0);
	float speck = step(0.93, hash3(fleck_cell + 7.0)) * smoothstep(0.34, 0.08, length(fleck_at - fleck_centre));
	col = mix(col, vec3(0.78, 0.82, 0.92), speck * 0.55);

	// The fractures. The strike's own frame: out of the surface, towards where the cracks fan, and across.
	vec3 out_of = normalize(impact);
	vec3 along = normalize(fan - out_of * dot(fan, out_of));
	vec3 across = cross(out_of, along);
	vec3 from_strike = p - impact;
	float r = length(from_strike);
	float a = atan(dot(from_strike, across), dot(from_strike, along));
	float width_cut = 0.0;
	float deep = 0.0;
	float lip = 0.0;
	float shade = 1.0;
	float half_width = 0.016 + 0.016 * progress;
	for (int i = 0; i < MAIN_CRACKS + FINE_CRACKS; i++) {
		bool fine = i >= MAIN_CRACKS;
		float k = float(i) + seed * 0.37;
		float h = hash2(vec2(k, 1.0));
		float h2 = hash2(vec2(k, 2.0));
		float birth = fine ? 0.38 + 0.25 * h2 : 0.07 * h2;
		float full = fine ? 0.3 + 0.25 * h : 0.8 + 0.4 * h;
		float theta0 = fine ? (h2 * 2.0 - 1.0) * 2.4 : (float(i) - 2.0) * 0.6 + (h - 0.5) * 0.3;
		float u = clamp((progress - birth) / (1.0 - birth), 0.0, 1.0);
		float reach = full * (1.0 - pow(1.0 - u, 3.0));
		vec3 c = crack(r, a, theta0, k, reach, full, half_width * (fine ? 0.55 : 1.0), 0.3 + 0.1 * h, 0.55 + 0.1 * h2);
		float aa = fwidth(c.x) * 0.8 + 0.0006;
		float line = 1.0 - smoothstep(-aa, aa, c.x);
		width_cut = max(width_cut, line);
		deep = max(deep, c.y * (fine ? 0.0 : 1.0) * smoothstep(0.3, 0.9, c.z));
		lip = max(lip, (1.0 - smoothstep(0.0, 0.012 + aa, c.x)) * (1.0 - line));
		shade = min(shade, 1.0 - 0.22 * (1.0 - smoothstep(0.0, 0.03, c.x)));
	}
	// Where the pick lands the stone is crushed to a dark scar.
	float scar = (1.0 - smoothstep(0.012, 0.045, r)) * smoothstep(0.0, 0.1, progress);
	width_cut = max(width_cut, scar);
	col *= shade;
	col += lip * (0.1 + 0.22 * hit) * vec3(1.0, 0.95, 0.85);
	col = mix(col, vec3(0.012, 0.01, 0.016), width_cut * 0.96);

	ALBEDO = col;
	ROUGHNESS = 0.62 - 0.2 * speck - 0.1 * lip;
	SPECULAR = 0.5;
	vec3 glow_out = crack_glow * deep * (0.05 + 0.25 * progress * progress);
	EMISSION = glow_out + rim_colour * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * 0.18;
}
