shader_type spatial;
#include "res://noise.gdshaderinc"
// Pale pine for the crates: grain along each plank, worn corners and a dark nail at each end. Every part sets
// its own size, its long axis and a seed as instance uniforms, so one material serves every plank, and `flash`
// turns a whole crate bright for a hit.

instance uniform vec3 half_size = vec3(0.1);
instance uniform vec3 along = vec3(1.0, 0.0, 0.0);
instance uniform float seed = 0.0;
instance uniform float flash = 0.0;
uniform vec3 pale : source_color = vec3(0.86, 0.62, 0.34);
uniform vec3 dark : source_color = vec3(0.6, 0.38, 0.19);

varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	float a = dot(lpos, along);
	vec3 across = lpos - along * a;
	float rings = sin((across.x + across.y + across.z) * 90.0 + fbm(vec2(a * 5.0 + seed, seed * 3.1)) * 9.0 + seed * 7.0);
	float grain = 0.5 + 0.5 * rings;
	float blotch = fbm(vec2(a * 3.0 + seed * 5.0, (across.x + across.y + across.z) * 4.0));
	vec3 col = mix(dark, pale, 0.35 + 0.4 * grain * grain + 0.3 * blotch);
	col *= 0.9 + 0.2 * fract(seed * 7.13);
	// Worn corners: the plank's own edges catch the light.
	vec3 d = half_size - abs(lpos);
	float lo = min(d.x, min(d.y, d.z));
	float hi = max(d.x, max(d.y, d.z));
	float mid = d.x + d.y + d.z - lo - hi;
	col = mix(col * 0.62, col * 1.1, smoothstep(0.0, 0.012, mid));
	// A nail near each end of a thin plank, on the face that looks out.
	float length_half = dot(half_size, abs(along));
	float thin = min(half_size.x, min(half_size.y, half_size.z));
	vec3 face_axis = step(d, vec3(lo + 0.0001));
	vec3 third = clamp(vec3(1.0) - abs(along) - face_axis, 0.0, 1.0);
	float across_face = dot(lpos, third);
	float nail = smoothstep(0.011, 0.007, length(vec2(abs(a) - (length_half - 0.035), across_face)));
	col = mix(col, vec3(0.1, 0.09, 0.08), nail * step(thin, 0.02) * step(lo, 0.003));
	ALBEDO = mix(col, vec3(1.0, 0.62, 0.3), flash * 0.25);
	// Bright, not white: a hot warm tint and the surface's own colour as emission, so the grain and the pattern stay readable.
	EMISSION = (col * 0.8 + vec3(0.6, 0.2, 0.03)) * flash * 0.7;
	ROUGHNESS = mix(0.72, 0.4, flash);
	SPECULAR = 0.3;
}
