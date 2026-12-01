shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
#include "res://noise.gdshaderinc"
// A calm lake: a deep teal that goes pale where the water is shallow at the shore, a slow shimmer of small ripples that
// break the sky's reflection into soft, bright glints, and a few long swells. The sky is reflected by the material's own
// low roughness (the scene's sky is the reflection), so the surface only needs the ripples' normals.

uniform vec3 deep : source_color = vec3(0.05, 0.3, 0.42);
uniform vec3 shallow : source_color = vec3(0.26, 0.66, 0.66);
uniform float ripple_scale = 1.8;
uniform float ripple_strength = 0.16;
uniform vec2 shore_centre = vec2(0.0, 0.0);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 ripple(vec2 p, float t) {
	float a = vnoise(p * ripple_scale + vec2(t * 0.11, t * 0.07));
	float b = vnoise(p * ripple_scale * 2.3 - vec2(t * 0.09, -t * 0.13) + 4.0);
	float c = vnoise(p * ripple_scale * 0.45 + vec2(-t * 0.04, t * 0.03) + 9.0);
	return vec2(a - 0.5, b - 0.5) + vec2(c - 0.5) * 0.7;
}

void fragment() {
	float t = TIME;
	vec2 e = vec2(0.05, 0.0);
	vec2 p = wpos.xz;
	vec2 g = ripple(p, t);
	vec2 gx = ripple(p + e.xy, t);
	vec2 gz = ripple(p + e.yx, t);
	float h = g.x + g.y;
	float hx = gx.x + gx.y;
	float hz = gz.x + gz.y;
	vec3 n = normalize(vec3(-(hx - h) / 0.05 * ripple_strength * 0.15, 1.0, -(hz - h) / 0.05 * ripple_strength * 0.15));
	// The water is shallow near the shore (its edge is where the lawn ends) and deep a few metres out.
	float shore = clamp(wpos.x - 8.2, 0.0, 6.0) / 6.0;
	float shore_z = clamp(-3.4 - wpos.z, 0.0, 6.0) / 6.0;
	float depth = clamp(max(shore, shore_z), 0.0, 1.0);
	vec3 col = mix(shallow, deep, smoothstep(0.0, 0.8, depth));
	ALBEDO = col;
	NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
	ROUGHNESS = 0.06;
	SPECULAR = 0.65;
	METALLIC = 0.0;
}
