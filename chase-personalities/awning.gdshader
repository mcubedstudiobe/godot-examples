shader_type spatial;
render_mode cull_disabled;
// A striped cloth awning. UV.x runs along the stripes' repeat (the awning's width), UV.y across it. On the valance (the
// hanging flap), `scallop` cuts a row of rounded tongues from its lower edge.

uniform vec3 stripe_a : source_color = vec3(0.9, 0.18, 0.2);
uniform vec3 stripe_b : source_color = vec3(0.97, 0.94, 0.88);
uniform float stripes = 10.0;
uniform float scallop = 0.0;
uniform vec3 rim_colour : source_color = vec3(1.0, 0.9, 0.7);

void fragment() {
	float s = step(0.5, fract(UV.x * stripes));
	vec3 c = mix(stripe_a, stripe_b, s);
	float weave = 0.5 + 0.5 * sin(UV.x * 900.0) * sin(UV.y * 900.0);
	c *= 0.96 + 0.06 * weave;
	ALBEDO = c;
	ROUGHNESS = 0.8;
	float a = 1.0;
	if (scallop > 0.5) {
		float tongue = abs(fract(UV.x * stripes * 0.5) - 0.5) * 2.0;
		float lower = 1.0 - 0.38 * tongue * tongue;
		a = 1.0 - smoothstep(lower - 0.05, lower, UV.y);
	}
	ALPHA = a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA_ANTIALIASING_EDGE = 0.25;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	EMISSION = c * 0.06 + rim_colour * rim * 0.12;
}
