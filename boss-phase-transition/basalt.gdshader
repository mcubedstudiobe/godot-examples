shader_type spatial;
#include "res://noise.gdshaderinc"
// The forge floor: dark basalt cut into big irregular slabs by seams that still glow from the lava underneath, with
// a few scorch marks and a worn, brighter middle. The seams are the only part that shines, a hot orange that
// pulses very slowly, so the lava channels read as the arena's accent light and not as a second sun.

uniform vec3 stone_dark : source_color = vec3(0.045, 0.04, 0.05);
uniform vec3 stone_light : source_color = vec3(0.17, 0.145, 0.14);
uniform vec3 seam_colour : source_color = vec3(1.0, 0.36, 0.07);
uniform float cell = 1.25;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Distance to the nearest cell edge of a jittered grid (a cheap Voronoi): 0 on a seam, bigger inside a slab.
vec2 slabs(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(hash21(i + g + 7.3), hash21(i + g + 19.1));
			float d = length(g + o * 0.8 + 0.1 - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = i + g;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec2(d2 - d1, hash21(id));
}

void fragment() {
	vec2 p = wpos.xz / cell;
	vec2 s = slabs(p);
	float seam = smoothstep(0.1, 0.0, s.x);
	float grain = fbm(wpos.xz * 5.0);
	float tone = mix(0.55, 1.0, s.y) * mix(0.7, 1.15, grain);
	vec3 stone = mix(stone_dark, stone_light, tone * 0.8);
	// Worn, scorched middle: the floor is a little lighter and smoother where the fighters stand.
	float radius = length(wpos.xz);
	stone *= mix(1.25, 0.85, smoothstep(2.0, 6.0, radius));
	float scorch = smoothstep(0.55, 0.8, fbm(wpos.xz * 1.4 + 3.0)) * 0.55;
	stone = mix(stone, vec3(0.02), scorch);
	// Seams glow harder toward the lava at the edge of the platform.
	float heat = 0.35 + 0.65 * smoothstep(1.5, 6.0, radius);
	float pulse = 0.85 + 0.15 * sin(TIME * 0.9 + s.y * 6.0 + radius);
	ALBEDO = stone;
	EMISSION = seam_colour * seam * heat * pulse * 1.1;
	ROUGHNESS = mix(0.95, 0.6, grain * 0.5);
	SPECULAR = 0.3;
}
