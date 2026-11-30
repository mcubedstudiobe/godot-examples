shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled;
// Soft streaks of light: a bright base that fades upward, broken into rays across its width. Used
// for the gold light that spills from the chest. `strength` fades it in and out.

uniform vec4 tint : source_color = vec4(1.0, 0.78, 0.32, 1.0);
uniform float strength = 0.0;
uniform float streaks = 14.0;
uniform float falloff = 1.6;

float hash(float n) {
	return fract(sin(n * 91.3458) * 47453.5453);
}

void fragment() {
	float rays = 0.55 + 0.45 * hash(floor(UV.x * streaks));
	float soft = smoothstep(0.0, 0.18, UV.x) * smoothstep(1.0, 0.82, UV.x);
	float up = pow(clamp(UV.y, 0.0, 1.0), falloff);
	ALBEDO = tint.rgb * strength * up * rays * soft * 0.5;
	ALPHA = 1.0;
}
