shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;
// The capsule's glass: mostly clear, with a bent view of whatever is behind it, a bright rim where the glass turns away from the
// eye, and two soft window reflections that stay put relative to the camera as the capsule rocks. Nothing is clipped: the
// brightest the glass ever adds is a little under one.
//
// The refraction reads the screen as it was before any glass was drawn, so it shows the opaque things behind it (the cloud, the
// grass, the trees) bent a little. Mist and other see-through layers show through the plain blend instead.

uniform sampler2D behind : hint_screen_texture, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.74, 0.92, 0.96);
uniform float clear_alpha = 0.2;
uniform float rim_alpha = 0.8;
uniform float bend = 0.045;
uniform float shine = 0.55;
uniform float rock = 0.0;

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float facing = clamp(dot(n, normalize(VIEW)), 0.0, 1.0);
	float edge = pow(1.0 - facing, 2.2);
	// A thin dark line right at the silhouette, with a bright rim just inside it, draws the shape against pale mist.
	float outline = smoothstep(0.5, 0.92, 1.0 - facing);
	float inner_rim = smoothstep(0.3, 0.42, 1.0 - facing) * (1.0 - smoothstep(0.42, 0.55, 1.0 - facing));
	// A thick rounded wall bends the view toward the middle of the shape.
	vec2 pull = n.xy * bend * (0.35 + 0.65 * edge);
	vec3 bent = textureLod(behind, SCREEN_UV - pull, 0.0).rgb;
	vec3 glass = bent * mix(vec3(1.0), tint, 0.35 + 0.4 * edge);
	// Two soft window reflections: a tall one on the upper left and a thin cool one on the right.
	float window = pow(max(dot(n, normalize(vec3(-0.62, 0.34, 0.7))), 0.0), 26.0);
	float cool = pow(max(dot(n, normalize(vec3(0.78, 0.1, 0.62))), 0.0), 60.0);
	float top = smoothstep(-0.05, 0.35, local.y + 0.02);
	vec3 shine_col = vec3(1.0, 0.98, 0.94) * window * shine * 0.9 + vec3(0.7, 0.88, 1.0) * cool * shine * 0.5;
	ALBEDO = vec3(0.0);
	// Thick glass turns darker and bluer toward its edge, which is what draws the shape against a pale background.
	vec3 wall = vec3(0.2, 0.44, 0.56);
	EMISSION = mix(glass * 0.9, wall, clamp(edge * 0.85 + outline * 0.3, 0.0, 0.92)) + tint * edge * 0.12 + vec3(0.62, 0.8, 0.86) * inner_rim * 0.3 + shine_col * mix(0.6, 1.0, top);
	ALPHA = clamp(clear_alpha + rim_alpha * edge + outline * 0.25 + inner_rim * 0.12 + (window + cool) * 0.28, 0.0, 0.96);
	ROUGHNESS = 0.04;
	SPECULAR = 0.8;
	METALLIC = 0.0;
}
