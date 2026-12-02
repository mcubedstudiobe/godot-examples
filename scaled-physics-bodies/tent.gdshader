shader_type spatial;
render_mode cull_disabled;
// Striped tent canvas: two alternating colours, soft folds, and (for a valance) a scalloped lower edge that is cut with discard.
// The stripes come from the quad's UV, so the canvas keeps its pattern wherever the quad is put.

uniform vec3 colour_a : source_color = vec3(0.83, 0.12, 0.14);
uniform vec3 colour_b : source_color = vec3(0.98, 0.93, 0.8);
uniform float stripes = 24.0;
uniform float scallops = 0.0;

void fragment() {
	float band = step(0.5, fract(UV.x * stripes));
	vec3 col = mix(colour_a, colour_b, band);
	col *= 0.9 + 0.1 * cos(UV.x * stripes * 6.28318);
	if (scallops > 0.0) {
		float x = 2.0 * fract(UV.x * scallops) - 1.0;
		float h = sqrt(max(1.0 - x * x, 0.0));
		if (UV.y > 0.45 + 0.55 * h) {
			discard;
		}
		col *= 0.8 + 0.2 * smoothstep(0.0, 0.45, 0.45 + 0.55 * h - UV.y);
	}
	ALBEDO = col;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
