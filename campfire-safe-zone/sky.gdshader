shader_type sky;
// The night sky: a gradient from the horizon up, a scatter of faint stars and the moon, a soft-edged disc with a halo. The lesson
// (campfire.gd) sets the colours, so the moon is neutral in the plain version and pale blue once the temperature layer is on.

uniform vec3 horizon_colour : source_color = vec3(0.1, 0.12, 0.16);
uniform vec3 zenith_colour : source_color = vec3(0.04, 0.05, 0.08);
uniform vec3 moon_direction = vec3(0.35, 0.45, -0.82);
uniform vec3 moon_colour : source_color = vec3(0.8, 0.82, 0.86);
uniform float moon_radius = 0.052;
uniform float star_strength = 0.6;

float hash13(vec3 p) {
	uvec3 q = uvec3(ivec3(floor(p) + 512.0)) * uvec3(1597334673u, 3812015801u, 2798796415u);
	uint n = (q.x ^ q.y ^ q.z) * 1597334673u;
	n ^= n >> 15u;
	n *= 2246822519u;
	n ^= n >> 13u;
	return float(n) * (1.0 / 4294967296.0);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float up = clamp(d.y, 0.0, 1.0);
	vec3 col = mix(horizon_colour, zenith_colour, pow(up, 0.5));
	// Stars: one candidate per cell of a grid on the sphere, a few of them lit, each a soft dot with its own brightness.
	vec3 g = d * 70.0;
	float lit = step(0.955, hash13(g));
	vec3 cell = fract(g) - 0.5;
	float dot_ = smoothstep(0.34, 0.0, length(cell));
	float twinkle = 0.35 + 0.65 * hash13(g + 11.0);
	col += vec3(0.75, 0.82, 1.0) * lit * dot_ * twinkle * star_strength * smoothstep(0.02, 0.35, d.y);
	// The moon: a disc that fades at its rim, a little darker in two broad patches, with a wide halo round it.
	vec3 md = normalize(moon_direction);
	float c = dot(d, md);
	float ang = acos(clamp(c, -1.0, 1.0));
	float disc = smoothstep(moon_radius, moon_radius * 0.9, ang);
	vec3 side = normalize(cross(md, vec3(0.0, 1.0, 0.0)));
	vec3 high = cross(side, md);
	vec2 p = vec2(dot(d, side), dot(d, high)) / moon_radius;
	float maria = smoothstep(0.55, 0.1, length(p - vec2(-0.25, 0.2))) * 0.18 + smoothstep(0.4, 0.05, length(p - vec2(0.3, -0.25))) * 0.14;
	float limb = 1.0 - 0.18 * smoothstep(0.55, 1.0, length(p));
	float halo = exp(-ang * 11.0) * 0.38 + exp(-ang * 3.2) * 0.06;
	col += moon_colour * (disc * (1.55 - maria) * limb + halo);
	COLOR = col;
}
