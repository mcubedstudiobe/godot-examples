shader_type spatial;
render_mode blend_mix, depth_draw_opaque, specular_schlick_ggx;
// The fountain's water: clear turquoise with slow ripples, a bright sparkle where the ripples catch the sun and a paler rim
// where it meets the basin. UV is the surface's own plane, centred on the fountain.

uniform vec3 deep : source_color = vec3(0.12, 0.5, 0.62);
uniform vec3 shallow : source_color = vec3(0.42, 0.82, 0.86);
uniform float clock = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float ripple = sin(r * 26.0 - clock * 2.4) * 0.5 + 0.5;
	float ripple2 = sin(p.x * 14.0 + sin(p.y * 9.0 + clock) * 1.2 + clock * 0.7) * 0.5 + 0.5;
	float mixv = mix(ripple, ripple2, 0.5);
	vec3 c = mix(deep, shallow, smoothstep(0.35, 1.0, r) * 0.6 + mixv * 0.25);
	ALBEDO = c;
	ROUGHNESS = 0.35;
	METALLIC = 0.0;
	SPECULAR = 0.35;
	NORMAL_MAP = vec3(0.5 + (mixv - 0.5) * 0.18, 0.5 + (ripple2 - 0.5) * 0.18, 1.0);
	EMISSION = vec3(0.7, 0.9, 0.95) * pow(mixv, 6.0) * 0.12 + c * 0.05;
}
