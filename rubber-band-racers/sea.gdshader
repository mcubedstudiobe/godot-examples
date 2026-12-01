shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
#include "res://noise.gdshaderinc"
// The sea: clear turquoise over the sand that deepens through teal to a rich blue, measured from the depth texture as the
// vertical depth of the water above whatever lies behind it. A foam edge and slow wash lines follow the shoreline and the
// pier's pilings, soft ripples break the sky's reflection, and bright glints sparkle on the swells. The sky itself is
// reflected by the material's low roughness, so the surface only needs the ripples' normals.

uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 shallow : source_color = vec3(0.50, 0.95, 0.86);
uniform vec3 mid : source_color = vec3(0.07, 0.74, 0.82);
uniform vec3 deep : source_color = vec3(0.02, 0.36, 0.70);
uniform vec3 foam_colour : source_color = vec3(1.0, 1.0, 0.97);
uniform float ripple_scale = 0.45;
uniform float ripple_strength = 0.07;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float swell(vec2 p, float t) {
	float a = vnoise(p * ripple_scale + vec2(t * 0.17, t * 0.09));
	float b = vnoise(p * ripple_scale * 2.4 - vec2(t * 0.13, -t * 0.19) + 4.0);
	float c = vnoise(p * ripple_scale * 0.35 + vec2(-t * 0.05, t * 0.04) + 9.0);
	return a + b * 0.25 + c * 1.0;
}

void fragment() {
	float t = TIME;
	vec2 p = wpos.xz;
	float dist = length(VERTEX);
	float calm = smoothstep(30.0, 200.0, dist);
	// Ripple normals from a small height field: three samples and two differences.
	float e = 0.12;
	float h0 = swell(p, t);
	float hx = swell(p + vec2(e, 0.0), t);
	float hz = swell(p + vec2(0.0, e), t);
	float k = ripple_strength * (1.0 - calm);
	vec3 n = normalize(vec3(-(hx - h0) / e * k, 1.0, -(hz - h0) / e * k));
	vec3 nv = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	NORMAL = nv;

	// The vertical depth of the water here: the sea level minus the height of whatever the depth texture sees behind.
	float depth_raw = texture(depth_tex, SCREEN_UV).r;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth_raw);
	vec4 behind = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	behind.xyz /= behind.w;
	float floor_y = (INV_VIEW_MATRIX * vec4(behind.xyz, 1.0)).y;
	float dep = max(wpos.y - floor_y, 0.0);

	vec3 col = mix(shallow, mid, smoothstep(0.05, 1.1, dep));
	col = mix(col, deep, smoothstep(1.0, 6.0, dep));
	float tint_patch = fbm(p * 0.03 + vec2(t * 0.01, 0.0));
	col *= 0.93 + 0.14 * tint_patch;

	// Foam: a bright thin edge where the water ends, and wash lines that creep up the sand and fall back.
	float wobble = vnoise(p * 1.6 + vec2(t * 0.3, 0.0)) * 0.08;
	float edge = 1.0 - smoothstep(0.0, 0.07 + wobble, dep);
	float wash = sin(dep * 16.0 - t * 1.1 + vnoise(p * 0.6) * 6.0);
	float lines = smoothstep(0.7, 0.98, wash) * (1.0 - smoothstep(0.08, 0.5, dep)) * smoothstep(0.03, 0.12, dep);
	float foam = clamp(edge + lines * 0.7, 0.0, 1.0);
	foam *= 0.75 + 0.25 * vnoise(p * 7.0 + t * 0.2);

	// Glints: sparse bright points that drift over the swells, more of them toward the horizon.
	float g1 = vnoise(p * 1.5 + vec2(t * 0.5, t * 0.3));
	float g2 = vnoise(p * 1.1 - vec2(t * 0.4, -t * 0.25) + 6.0);
	float glint = smoothstep(0.62, 0.9, g1 * g2 * 1.6) * smoothstep(0.4, 2.0, dep) * (1.0 - smoothstep(60.0, 220.0, dist));
	float grazing = pow(1.0 - clamp(dot(nv, normalize(VIEW)), 0.0, 1.0), 2.0);

	ALBEDO = mix(col, foam_colour, foam);
	EMISSION = vec3(1.0, 0.97, 0.88) * glint * (0.15 + 0.4 * grazing);
	ROUGHNESS = mix(0.05, 0.6, foam);
	SPECULAR = 0.4;
	METALLIC = 0.0;
	ALPHA = clamp(mix(0.22, 1.0, smoothstep(0.0, 1.0, dep)) + foam, 0.0, 1.0);
}
