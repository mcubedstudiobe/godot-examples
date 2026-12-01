shader_type spatial;
render_mode cull_disabled;
// Painted or woven stripes in two colours, for beach towels, deck-chair canvas, umbrella panels and a lifebuoy: `count`
// bands along the mesh's U (axis 0) or V (axis 1) coordinate, with a softened edge. `wrinkle` lifts a flat sheet into soft
// folds in the vertex stage (a towel thrown down on the sand), with matching normals.

uniform vec3 colour_a : source_color = vec3(0.95, 0.35, 0.3);
uniform vec3 colour_b : source_color = vec3(1.0, 0.98, 0.92);
uniform float count = 8.0;
uniform int axis = 1;
uniform float edge = 0.04;
uniform float wrinkle = 0.0;
uniform float seed = 0.0;
uniform float roughness = 0.65;

varying vec2 cell;

float fold(vec2 p) {
	return sin(p.x * 5.1 + seed) * 0.5 + sin(p.y * 4.3 + p.x * 1.7 + seed * 2.0) * 0.5;
}

void vertex() {
	cell = UV;
	if (wrinkle > 0.0) {
		vec2 p = VERTEX.xz;
		float e = 0.05;
		float h = fold(p) * wrinkle;
		float hx = fold(p + vec2(e, 0.0)) * wrinkle;
		float hz = fold(p + vec2(0.0, e)) * wrinkle;
		VERTEX.y += h;
		NORMAL = normalize(vec3(-(hx - h) / e, 1.0, -(hz - h) / e));
	}
}

void fragment() {
	float u = axis == 0 ? cell.x : cell.y;
	float f = fract(u * count);
	float m = smoothstep(0.0, edge, f) * (1.0 - smoothstep(0.5 - edge * 0.5, 0.5 + edge * 0.5, f));
	vec3 col = mix(colour_b, colour_a, m);
	if (wrinkle > 0.0) {
		// A darker woven fringe along the two short ends of a towel.
		float fringe = smoothstep(0.0, 0.03, cell.y) * smoothstep(1.0, 0.97, cell.y);
		col *= 0.8 + 0.2 * fringe;
	}
	ALBEDO = col;
	ROUGHNESS = roughness;
	SPECULAR = 0.3;
}
