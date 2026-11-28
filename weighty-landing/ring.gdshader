shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
// An expanding ring of air: a thin bright circle that widens and fades.
uniform float progress = 0.0;
uniform vec3 tint : source_color = vec3(0.8, 0.92, 1.0);

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float r = 0.12 + 0.88 * progress;
	float width = 0.035 + 0.05 * progress;
	float ring = exp(-pow((d - r) / width, 2.0));
	float inner = exp(-pow((d - r * 0.78) / (width * 1.5), 2.0)) * 0.35;
	ALBEDO = tint * (ring + inner) * (1.0 - progress) * 0.9;
	ALPHA = 1.0;
}
