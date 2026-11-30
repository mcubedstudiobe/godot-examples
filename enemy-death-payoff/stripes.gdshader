shader_type spatial;
// Hazard stripes and conveyor treads: diagonal bands in two colours, optionally scrolling.
uniform vec4 colour_a : source_color = vec4(0.96, 0.78, 0.12, 1.0);
uniform vec4 colour_b : source_color = vec4(0.09, 0.09, 0.11, 1.0);
uniform float bands = 6.0;
uniform float slant = 1.0;
uniform float scroll = 0.0;
uniform float roughness_amount = 0.45;
uniform float metal = 0.0;

void fragment() {
	float t = (UV.x * slant + UV.y) * bands + TIME * scroll;
	float band = smoothstep(0.46, 0.54, abs(fract(t) - 0.5) * 2.0 * 0.5 + 0.25);
	vec3 base = mix(colour_b.rgb, colour_a.rgb, step(0.5, fract(t)));
	// A little wear along the edges keeps the stripes from looking printed.
	float wear = 0.9 + 0.1 * sin(UV.x * 90.0 + UV.y * 40.0);
	ALBEDO = base * wear;
	ROUGHNESS = roughness_amount;
	METALLIC = metal;
}
