shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, fog_disabled;
// The magnet's reach drawn on the ground: a soft disc, a bright edge and a slow ring of dashes.

uniform vec3 tint : source_color = vec3(0.55, 0.85, 1.0);
uniform float radius_fraction = 0.9;

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) / radius_fraction;
	float d = length(p);
	float edge = smoothstep(0.03, 0.0, abs(d - 1.0));
	float disc = smoothstep(1.0, 0.5, d) * 0.03;
	float a = atan(p.y, p.x);
	float dashes = smoothstep(0.2, 0.5, sin(a * 28.0 - TIME * 1.6));
	float ring = smoothstep(0.03, 0.0, abs(d - 0.93)) * dashes * 0.55;
	ALBEDO = tint;
	ALPHA = clamp(edge * 0.3 + disc + ring * 0.35, 0.0, 1.0) * step(d, 1.05);
}
