shader_type spatial;
#include "res://noise.gdshaderinc"
// Varnished planks. The grain is worked out from the world position, so the desk's planks run on
// across every piece that uses it and no UVs or textures are needed.

uniform vec3 dark : source_color = vec3(0.2, 0.095, 0.045);
uniform vec3 light : source_color = vec3(0.45, 0.25, 0.12);
uniform float plank_width = 0.85;
uniform float seed = 0.0;
uniform float gloss = 0.32;
varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// p.x runs along the grain, p.y across it.
float grain(vec2 p, float plank) {
	float s = seed + plank * 7.31;
	float warp = fbm(vec2(p.x * 0.28, p.y * 1.4) + s) * 2.4;
	float rings = sin((p.y + warp) * 8.0 + fbm(vec2(p.x * 0.8, p.y * 3.0) + s) * 4.0) * 0.5 + 0.5;
	float fine = vnoise(vec2(p.x * 2.6, p.y * 64.0) + s);
	return rings * 0.6 + fine * 0.4;
}

vec2 plane(vec3 wp, bool top) {
	return top ? vec2(wp.x, wp.z) : vec2(wp.x, wp.y);
}

void fragment() {
	bool top = world_normal.y > 0.5;
	vec2 p = plane(world_pos, top);
	float plank = floor(p.y / plank_width);
	float local = fract(p.y / plank_width);
	float tone = hash21(vec2(plank, seed));
	float g = grain(p, plank);
	vec3 base = mix(dark, light, clamp(g * 0.9 + (tone - 0.5) * 0.35, 0.0, 1.0));
	float seam = smoothstep(0.012, 0.0, min(local, 1.0 - local) * plank_width);
	base *= 1.0 - seam * 0.75;
	ALBEDO = base;
	ROUGHNESS = mix(0.62, 0.32, gloss * (0.6 + 0.4 * g));
	SPECULAR = 0.5;
	CLEARCOAT = gloss;
	CLEARCOAT_ROUGHNESS = 0.22;
	// A faint bump from the grain.
	float e = 0.01;
	vec2 gradient = vec2(grain(p + vec2(e, 0.0), plank) - grain(p - vec2(e, 0.0), plank),
			grain(p + vec2(0.0, e), plank) - grain(p - vec2(0.0, e), plank));
	vec3 bump = top ? vec3(-gradient.x, 0.0, -gradient.y) : vec3(-gradient.x, -gradient.y, 0.0);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(bump * 0.35, 0.0)).xyz);
}
