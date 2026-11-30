shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled;
// A ring on the puddle where a drip landed. `age` runs from 0 (just landed) to 1 (gone).

uniform vec4 tint : source_color = vec4(0.7, 0.88, 1.0, 1.0);
instance uniform float age = 1.0;

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float ring_at = 0.15 + age * 0.8;
	float ring = smoothstep(0.1, 0.0, abs(r - ring_at));
	ALBEDO = tint.rgb * ring * (1.0 - age) * 1.4;
	ALPHA = 1.0;
}
