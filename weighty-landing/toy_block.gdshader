shader_type spatial;
#include "res://noise.gdshaderinc"
// A painted wooden toy block: a coat of coloured lacquer over wood grain, worn pale at the edges, with a
// raised cream shape on each side. The face number comes in on the vertex colour.

uniform vec3 paint : source_color = vec3(0.85, 0.18, 0.14);
uniform vec3 shape_colour : source_color = vec3(0.98, 0.93, 0.8);
uniform int shape = 0; // 0 star, 1 ring, 2 triangle, 3 diamond, 4 moon
uniform float seed = 0.0;
varying vec2 uv_face;
varying float face_id;

void vertex() {
	uv_face = UV;
	face_id = COLOR.r * 5.0;
}

float sd_star(vec2 p, float outer_r, float inner_r) {
	float a = atan(p.x, p.y);
	float seg = 6.2831853 / 5.0;
	float d = abs(mod(a + seg * 0.5, seg) - seg * 0.5) / (seg * 0.5); // 0 at a point, 1 between
	return length(p) - mix(outer_r, inner_r, smoothstep(0.0, 1.0, d));
}

float sd_tri(vec2 p, float r) {
	const float k = 1.7320508;
	p.x = abs(p.x) - r;
	p.y = p.y + r / k;
	if (p.x + k * p.y > 0.0) p = vec2(p.x - k * p.y, -k * p.x - p.y) / 2.0;
	p.x -= clamp(p.x, -2.0 * r, 0.0);
	return -length(p) * sign(p.y);
}

float shape_sdf(vec2 p, int kind) {
	if (kind == 0) return sd_star(p, 0.5, 0.22);
	if (kind == 1) return abs(length(p) - 0.4) - 0.1;
	if (kind == 2) return sd_tri(p * 1.1 + vec2(0.0, 0.1), 0.45);
	if (kind == 3) return (abs(p.x) + abs(p.y)) * 0.7071 - 0.36;
	return max(length(p) - 0.46, -(length(p - vec2(0.2, 0.1)) - 0.4));
}

void fragment() {
	vec2 p = (uv_face - 0.5) * 2.0;
	int kind = (shape + int(round(face_id))) % 5;
	float d = shape_sdf(p * 1.05, kind);
	float ink = smoothstep(0.012, -0.012, d);
	float g = fbm(vec2(uv_face.x * 2.0 + seed * 5.0, uv_face.y * 22.0 + seed * 3.0));
	vec3 lacquer = paint * (0.86 + 0.22 * g);
	// Worn pale at the corners and edges, where the paint rubbed through to the wood.
	float edge = max(abs(p.x), abs(p.y));
	float wear = smoothstep(0.88, 0.995, edge) * (0.5 + 0.5 * vnoise(uv_face * 18.0 + seed));
	vec3 wood = vec3(0.78, 0.58, 0.34) * (0.85 + 0.2 * g);
	vec3 col = mix(lacquer, wood, wear * 0.8);
	col = mix(col, shape_colour * (0.92 + 0.1 * g), ink);
	ALBEDO = col;
	ROUGHNESS = mix(0.34, 0.5, ink);
	SPECULAR = 0.6;
	CLEARCOAT = 0.5;
	CLEARCOAT_ROUGHNESS = 0.2;
	// The raised shape catches the light on one edge.
	float rim = smoothstep(0.05, 0.0, abs(d)) * 0.5;
	NORMAL = normalize(NORMAL + vec3(0.0, rim * 0.25, 0.0));
}
