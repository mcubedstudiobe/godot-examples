shader_type spatial;
// Quilted vinyl padding for the walls: diamond cells that puff out, a dark seam between them, a button at each
// corner and a worn, glossy sheen. The pattern is laid out in world space so every wall panel lines up.

uniform vec3 vinyl : source_color = vec3(0.26, 0.17, 0.36);
uniform vec3 seam : source_color = vec3(0.07, 0.04, 0.11);
uniform float cell = 0.55;
uniform vec2 plane_axes = vec2(0.0, 1.0); // which world axes lay the pattern out: x and y on a back wall

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = vec2(wpos.x * (1.0 - plane_axes.x) + wpos.z * plane_axes.x, wpos.y);
	// Diamond cells: the plane turned a quarter turn.
	vec2 q = vec2(p.x + p.y, p.x - p.y) / (cell * 1.4142);
	vec2 f = fract(q) - 0.5;
	float edge = max(abs(f.x), abs(f.y));
	float puff = smoothstep(0.5, 0.0, edge);
	vec2 grad = -sign(f) * smoothstep(0.1, 0.5, abs(f)) * 0.55;
	float crease = smoothstep(0.42, 0.5, edge);
	float tuft = 1.0 - smoothstep(0.03, 0.06, length(vec2(0.5) - abs(f)));
	vec3 col = vinyl * (0.72 + 0.5 * puff);
	col = mix(col, seam, crease * 0.85);
	col = mix(col, seam * 0.6, tuft);
	ALBEDO = col;
	NORMAL_MAP = vec3(0.5 + grad.x * 0.5, 0.5 + grad.y * 0.5, 1.0);
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = mix(0.28, 0.6, crease);
	SPECULAR = 0.55;
}
