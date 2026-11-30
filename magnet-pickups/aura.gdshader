shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, fog_disabled;
// The magnet's reach drawn on the ground: a soft disc and a thin bright edge.

uniform vec3 tint : source_color = vec3(0.55, 0.85, 1.0);
uniform float radius_fraction = 0.9;

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) / radius_fraction;
	float d = length(p);
	float edge = smoothstep(0.03, 0.0, abs(d - 1.0));
	float disc = smoothstep(1.0, 0.5, d) * 0.03;
	ALBEDO = tint;
	ALPHA = clamp(edge * 0.3 + disc, 0.0, 1.0) * step(d, 1.05);
}
