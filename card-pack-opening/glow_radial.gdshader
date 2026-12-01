shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// A soft round glow: bright at the middle, falling off smoothly to nothing well before the edge of its quad, so it has
// no visible edge in any frame. Used for the light that leaks from the pack and the burst when it rips.

uniform vec3 tint : source_color = vec3(1.0);
uniform float strength = 0.0;
uniform vec2 radii = vec2(0.5, 0.5); // how far the glow reaches sideways and up, as a share of the quad

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0 / radii;
	float r2 = dot(p, p);
	float g = exp(-r2 * 3.0) * smoothstep(1.0, 0.55, sqrt(r2));
	ALBEDO = tint * strength * g;
	ALPHA = 1.0;
}
