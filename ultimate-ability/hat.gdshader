shader_type spatial;
#include "res://noise.gdshaderinc"
// Hat cloth: a plain dyed fabric with a faint weave, optional gold stars (the wizard's hat) and optional stitched padding
// (the trainees' caps), and a soft rim so the shape holds against a dark sky. The mesh is a lathe, so UV.x runs round the hat
// and UV.y up it.

uniform vec3 colour : source_color = vec3(0.3, 0.14, 0.55);
uniform vec3 colour_light : source_color = vec3(0.42, 0.24, 0.72);
uniform vec3 mark : source_color = vec3(1.0, 0.8, 0.3);
uniform float stars = 0.0;
uniform float padding = 0.0;
uniform vec3 rim_colour : source_color = vec3(0.8, 0.6, 1.0);

void fragment() {
	vec2 q = vec2(UV.x * 24.0, UV.y * 12.0);
	float weave = 0.5 + 0.5 * sin(q.x * 6.0) * sin(q.y * 6.0);
	vec3 col = mix(colour, colour_light, weave * 0.25 + 0.15 * fbm(q * 2.0));
	float star = dots(vec2(UV.x * 14.0, UV.y * 9.0) + vec2(3.0, 1.0), 0.34) * stars;
	col = mix(col, mark, star * 0.9);
	// Padding: a stitched diamond quilt.
	vec2 g = vec2(UV.x * 18.0 + UV.y * 9.0, UV.x * 18.0 - UV.y * 9.0);
	vec2 f = abs(fract(g) - 0.5);
	float stitch = smoothstep(0.06, 0.02, min(f.x, f.y));
	float puff = 0.5 + 0.5 * cos((fract(g.x) - 0.5) * 6.2832) * cos((fract(g.y) - 0.5) * 6.2832);
	col = mix(col, mix(colour, colour_light, puff) * 1.05, padding * 0.9);
	col = mix(col, mark, stitch * padding * 0.5);
	ALBEDO = col;
	ROUGHNESS = 0.85;
	float f2 = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	// The underside of a cap in the air faces away from every light, so it gets a little of its own colour back.
	float under = clamp(-(INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, 0.0, 1.0);
	EMISSION = rim_colour * f2 * 0.35 + col * (0.04 + 0.3 * under);
}
