shader_type spatial;
// A cloth patch sewn onto a plush: a square of woven cloth, a dashed running stitch round the
// edge and a cross stitched in the middle. The thread sits a hair proud of the cloth.

uniform vec3 cloth : source_color = vec3(0.9, 0.5, 0.2);
uniform vec3 thread : source_color = vec3(0.95, 0.92, 0.85);
uniform float dashes = 9.0;

float stitch(vec2 p, float t) {
	return smoothstep(t, t * 0.6, abs(p.y)) * step(fract(p.x * dashes), 0.55);
}

void fragment() {
	vec2 p = UV - 0.5;
	vec2 weave = fract(UV * 36.0);
	float cloth_tone = 0.9 + 0.1 * step(0.5, weave.x) * step(0.5, weave.y);
	vec3 color = cloth * cloth_tone;
	// Running stitch inside the edge: dashes along each side.
	float inset = 0.4;
	float s = 0.0;
	s = max(s, stitch(vec2(p.x, p.y - inset), 0.026) * step(abs(p.x), inset));
	s = max(s, stitch(vec2(p.x, p.y + inset), 0.026) * step(abs(p.x), inset));
	s = max(s, stitch(vec2(p.y, p.x - inset), 0.026) * step(abs(p.y), inset));
	s = max(s, stitch(vec2(p.y, p.x + inset), 0.026) * step(abs(p.y), inset));
	// A cross in the middle.
	float cross_d = min(abs(p.x - p.y), abs(p.x + p.y)) * 0.7071;
	s = max(s, smoothstep(0.03, 0.018, cross_d) * step(max(abs(p.x), abs(p.y)), 0.2));
	// A frayed edge: the cloth darkens at the border.
	float edge = smoothstep(0.5, 0.42, max(abs(p.x), abs(p.y)));
	ALBEDO = mix(thread, color, 1.0 - s) * (0.7 + 0.3 * edge);
	ROUGHNESS = 0.9;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA = step(max(abs(p.x), abs(p.y)), 0.5);
}
