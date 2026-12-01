shader_type spatial;
#include "res://noise.gdshaderinc"
// Old, dusty wood: planks with their own tone, long streaks along the grain, darker seams and a film of dust. `along` is the way
// the grain runs and `across` the way the planks are laid side by side, both in the mesh's own space; a `plank` of 0 means one
// piece of wood. The same shader paints the floor, the walls, the beams and the door.

uniform vec3 tint : source_color = vec3(0.3, 0.2, 0.12);
uniform vec3 along = vec3(0.0, 0.0, 1.0);
uniform vec3 across = vec3(1.0, 0.0, 0.0);
uniform float plank = 0.18;
uniform float grain = 0.45;
uniform float dust = 0.35;
uniform float roughness_base = 0.86;
uniform float edge_light = 0.0;

varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	float v = dot(lpos, along);
	float u = dot(lpos, across);
	float id = plank > 0.0 ? floor(u / plank) : 0.0;
	float pu = plank > 0.0 ? fract(u / plank) : 0.5;
	float tone = 0.8 + 0.4 * hash21(vec2(id + 11.0, 3.0));
	float streaks = vnoise(vec2(u * 46.0 + id * 7.1, v * 1.7));
	float broad = fbm(vec2(u * 4.0 + id * 3.3, v * 0.8 + id));
	float seam = plank > 0.0 ? smoothstep(0.045, 0.0, min(pu, 1.0 - pu)) : 0.0;
	vec3 col = tint * tone * (0.62 + grain * (streaks * 0.6 + broad * 0.9));
	col *= 1.0 - 0.7 * seam;
	float film = fbm(vec2(u * 2.3 + 5.0, v * 2.3 + 1.0));
	col = mix(col, col * vec3(1.18, 1.16, 1.12) + vec3(0.012), dust * film);
	ALBEDO = col;
	ROUGHNESS = roughness_base - 0.12 * streaks;
	SPECULAR = 0.3;
	if (edge_light > 0.0) {
		RIM = edge_light;
		RIM_TINT = 0.6;
	}
}
