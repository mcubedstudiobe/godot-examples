shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled;
// The collision capsule as a clean wireframe: latitude and longitude lines of an even width on the
// screen, a bright outline at its silhouette and the faintest fill, drawn over everything.

uniform vec3 line_colour : source_color = vec3(0.35, 1.0, 0.85);
uniform float longitudes = 12.0;
uniform float latitudes = 14.0;
uniform float line_width = 1.6;

float grid(float v, float count) {
	float x = v * count;
	float d = abs(fract(x - 0.5) - 0.5) / max(fwidth(x), 0.0001);
	return 1.0 - clamp(d - line_width * 0.5 + 0.5, 0.0, 1.0);
}

void fragment() {
	float lines = max(grid(UV.x, longitudes), grid(UV.y, latitudes));
	float rim = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 3.0);
	float outline = smoothstep(0.55, 0.95, rim);
	ALBEDO = line_colour;
	ALPHA = clamp(max(lines * 0.85, outline) + 0.06 + rim * 0.1, 0.0, 1.0);
}
