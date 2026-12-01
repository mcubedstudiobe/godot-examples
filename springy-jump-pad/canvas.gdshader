shader_type spatial;
render_mode cull_disabled;
#include "res://noise.gdshaderinc"
// Tent canvas: red and cream stripes cut from panels, a faint weave, soft vertical folds and a dark seam between the panels.
// UV.x runs across the stripes and UV.y up the cloth.

uniform vec3 red : source_color = vec3(0.62, 0.07, 0.09);
uniform vec3 cream : source_color = vec3(0.92, 0.82, 0.62);
uniform float stripes = 28.0;
uniform float size_y = 14.0;
uniform float dim = 1.0;
uniform bool rings = false; // stripes run round the shape, along UV.y, instead of across it

void fragment() {
	float u = (rings ? UV.y : UV.x) * stripes;
	float panel = floor(u);
	float band = mod(panel, 2.0);
	float local = fract(u);
	float seam = smoothstep(0.0, 0.035, local) * smoothstep(1.0, 0.965, local);
	vec3 col = mix(red, cream, band);
	float weave = 0.5 + 0.5 * sin(UV.x * stripes * 90.0) * sin(UV.y * size_y * 14.0);
	float fold = 0.5 + 0.5 * sin(u * 6.2832 + fbm(vec2(panel * 3.1, UV.y * 2.0)) * 3.0);
	float sag = fbm(vec2(u * 0.7, UV.y * size_y * 0.22));
	col *= (0.82 + 0.18 * fold) * (0.9 + 0.2 * sag) * (0.93 + 0.07 * weave);
	col *= 0.7 + 0.3 * seam;
	ALBEDO = col * dim;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
