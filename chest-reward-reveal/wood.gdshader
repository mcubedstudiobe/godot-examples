shader_type spatial;
render_mode cull_disabled;
// Planked wood with a visible grain: boards stacked along one axis, each with its own tone, dark
// seams between them and a few knots. Boxes use their object-space position, the rounded lid uses
// its own UV (mode 1), so the planks run the same way on both.

uniform vec4 wood_a : source_color = vec4(0.46, 0.27, 0.12, 1.0);
uniform vec4 wood_b : source_color = vec4(0.27, 0.14, 0.06, 1.0);
uniform float planks = 5.0;
uniform int mode = 0;
uniform float length_scale = 1.0;

varying vec3 opos;
varying vec3 onormal;

float hash(vec2 p) {
	p = fract(p * vec2(0.3183099, 0.3678794) + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * (p.x + p.y));
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	opos = VERTEX;
	onormal = NORMAL;
}

void fragment() {
	vec2 q;
	if (mode == 1) {
		q = vec2(UV.x * length_scale, UV.y);
	} else if (abs(onormal.y) > 0.5) {
		q = vec2(opos.x, opos.z * 0.5);
	} else if (abs(onormal.z) > 0.5) {
		q = vec2(opos.x, opos.y * 0.5);
	} else {
		q = vec2(opos.z, opos.y * 0.5);
	}
	float board_f = q.y * planks * (mode == 1 ? 1.0 : 2.0);
	float board = floor(board_f);
	float within = fract(board_f);
	float tone = hash(vec2(board, 3.0));
	vec2 g = vec2(q.x * 1.4 + tone * 20.0, board_f * 9.0);
	float grain = vnoise(vec2(g.x * 1.2, g.y)) * 0.6 + vnoise(vec2(g.x * 4.0, g.y * 2.0)) * 0.4;
	float knot = smoothstep(0.88, 0.97, vnoise(vec2(q.x * 3.0 + tone * 9.0, board_f * 2.0)));
	vec3 col = mix(wood_a.rgb, wood_b.rgb, clamp(grain * 0.8 + tone * 0.35 - 0.1, 0.0, 1.0));
	col = mix(col, wood_b.rgb * 0.5, knot * 0.7);
	float seam = smoothstep(0.07, 0.0, within) + smoothstep(0.93, 1.0, within);
	col *= 1.0 - seam * 0.7;
	if (!FRONT_FACING) {
		col *= 0.35;
	}
	ALBEDO = col;
	ROUGHNESS = mix(0.62, 0.38, grain);
	SPECULAR = 0.5;
	RIM = 0.15;
}
