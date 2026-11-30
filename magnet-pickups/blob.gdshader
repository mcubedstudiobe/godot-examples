shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, shadows_disabled;
// A soft dark spot on the ground under something that hovers.

uniform float strength = 0.5;

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	ALBEDO = vec3(0.02, 0.0, 0.05);
	ALPHA = smoothstep(1.0, 0.1, d) * strength;
}
