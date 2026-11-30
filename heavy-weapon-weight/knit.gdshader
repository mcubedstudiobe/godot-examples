shader_type spatial;
// Knitted wool for the woolly hats: columns of stitches that shade like rows of little hills, one
// stripe of a second colour, and a soft fuzzy rim.

uniform vec4 wool : source_color = vec4(0.9, 0.25, 0.2, 1.0);
uniform vec4 band : source_color = vec4(1.0, 0.95, 0.85, 1.0);
uniform float ribs = 44.0;
uniform float rows = 30.0;
uniform float stripe_at = 0.3;
uniform float stripe_width = 0.07;

void fragment() {
	vec2 g = vec2(UV.x * ribs, UV.y * rows);
	vec2 f = fract(g) - 0.5;
	// Each stitch is a small ridge, and every other row is shifted half a stitch.
	float row = floor(g.y);
	float shift = mod(row, 2.0) * 0.5;
	float cx = fract(g.x + shift) - 0.5;
	float ridge = 0.5 + 0.5 * cos(cx * 6.2831853);
	float row_dip = 0.5 + 0.5 * cos(f.y * 6.2831853);
	float height = ridge * row_dip;
	float in_stripe = smoothstep(stripe_width, stripe_width - 0.012, abs(UV.y - stripe_at));
	vec3 colour = mix(wool.rgb, band.rgb, in_stripe);
	ALBEDO = colour * mix(0.62, 1.08, height);
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
	RIM = 0.6;
	RIM_TINT = 0.7;
}
