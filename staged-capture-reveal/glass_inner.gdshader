shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_front, unshaded, shadows_disabled;
// The inside wall of the glass, seen from within across the capsule: a faint tinted film that gives the glass its thickness.
uniform vec3 tint : source_color = vec3(0.7, 0.9, 0.95);
uniform float film = 0.15;

void fragment() {
	float facing = clamp(dot(normalize(-NORMAL), normalize(VIEW)), 0.0, 1.0);
	ALBEDO = tint;
	ALPHA = film * (0.5 + 0.9 * pow(1.0 - facing, 2.0));
}
