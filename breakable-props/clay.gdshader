shader_type spatial;
#include "res://noise.gdshaderinc"
// A glazed clay pot: terracotta with a cream band and a dark painted wave near the shoulder, a darker inside,
// and pale fresh clay on the broken edges. The vertex colour's red says which: 0 outside, 1 inside, 0.5 a break.
// `flash` turns the whole pot bright for a hit.

instance uniform float flash = 0.0;
instance uniform float seed = 0.0;
uniform vec3 clay : source_color = vec3(0.78, 0.36, 0.19);
uniform vec3 cream : source_color = vec3(0.95, 0.84, 0.62);
uniform vec3 paint : source_color = vec3(0.25, 0.12, 0.08);

varying vec3 lpos;
varying float shade;

void vertex() {
	lpos = VERTEX;
	shade = COLOR.r;
}

void fragment() {
	float mottle = fbm(vec2(atan(lpos.z, lpos.x) * 3.0 + seed, lpos.y * 9.0));
	vec3 outside = clay * (0.82 + 0.3 * mottle);
	float band = smoothstep(0.012, 0.0, abs(lpos.y - 0.4) - 0.032);
	float wave = smoothstep(0.012, 0.0, abs(lpos.y - (0.305 + 0.03 * sin(atan(lpos.z, lpos.x) * 12.0))) - 0.012);
	float rim = smoothstep(0.012, 0.0, abs(lpos.y - 0.505) - 0.012);
	outside = mix(outside, cream, band);
	outside = mix(outside, paint, max(wave, rim));
	vec3 inside = clay * 0.5 * (0.8 + 0.3 * mottle);
	vec3 fresh = vec3(0.93, 0.62, 0.42);
	vec3 col = mix(outside, inside, smoothstep(0.7, 1.0, shade));
	col = mix(col, fresh, smoothstep(0.3, 0.5, shade) * (1.0 - smoothstep(0.5, 0.7, shade)));
	ALBEDO = mix(col, vec3(1.0, 0.62, 0.3), flash * 0.25);
	// Bright, not white: a hot warm tint and the surface's own colour as emission, so the grain and the pattern stay readable.
	EMISSION = (col * 0.8 + vec3(0.6, 0.2, 0.03)) * flash * 0.7;
	ROUGHNESS = mix(0.55, 0.35, band + flash);
	SPECULAR = 0.35;
}
