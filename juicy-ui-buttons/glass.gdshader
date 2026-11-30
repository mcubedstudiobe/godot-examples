shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
// The helmet's glass: nearly clear in the middle, brighter toward the edge, with a soft curved
// highlight where the cabin lights hit it. Transparent, so the plush behind it stays crisp.

uniform vec3 tint : source_color = vec3(0.62, 0.86, 1.0);
uniform float edge_alpha = 0.32;
uniform float centre_alpha = 0.035;
uniform float glint = 1.0;
uniform float cut = -0.2; // below this height (in the dome's own space) the glass fades away

varying float height;

void vertex() {
	height = VERTEX.y;
}

void fragment() {
	float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.6);
	// A curved streak high on the left of the dome, the way a window light reflects.
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float streak = smoothstep(0.80, 0.92, dot(n, normalize(vec3(-0.55, 0.65, 0.52)))) * glint;
	ALBEDO = tint;
	ROUGHNESS = 0.04;
	SPECULAR = 1.0;
	METALLIC = 0.0;
	EMISSION = tint * f * 0.4 + vec3(1.0) * streak * 1.0;
	ALPHA = clamp(mix(centre_alpha, edge_alpha, f) + streak * 0.3, 0.0, 0.9);
}
