shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// A soft glow behind a card or around the pack: a rounded rectangle blurred outward, in the tier's colour. It never
// goes brighter than `strength` times the tint, so the card in front of it stays readable.

uniform vec3 tint : source_color = vec3(1.0);
uniform float strength = 0.0;
uniform vec2 quad_size = vec2(0.714, 1.0);
uniform vec2 inner_size = vec2(0.17, 0.238);
uniform float spread = 0.11;

float rr(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * quad_size;
	float d = rr(p, inner_size, 0.03);
	float g = exp(-max(d, 0.0) / spread * 2.6);
	vec2 edge = smoothstep(vec2(0.0), vec2(0.18), min(UV, vec2(1.0) - UV));
	ALBEDO = tint * strength * g * edge.x * edge.y * 1.3;
	ALPHA = 1.0;
}
