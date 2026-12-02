shader_type spatial;
render_mode cull_back;
// The painted face of a drum wheel. The drum is a cylinder whose axis is the mesh's own Y axis; six faces run round it, and each
// face holds one of three symbols: a cupcake, a star or a gift box, drawn here from distance functions so they stay crisp at any
// size. The pattern is fixed to the mesh, so spinning the drum node spins the pattern with it. `blur` smears the faces along the
// turn by that many radians while the wheel moves, and is zero at rest, so a resting symbol is never softened.

uniform float radius = 0.34;
uniform float blur = 0.0;
uniform float unit = 0.135;
uniform float half_width = 0.23;
uniform vec3 paper : source_color = vec3(1.0, 0.94, 0.8);
uniform vec3 ink : source_color = vec3(0.24, 0.11, 0.17);

const float FACES = 6.0;
const float FACE_ANGLE = 6.28318530718 / FACES;
const int TAPS = 7;

varying vec3 local;
varying vec3 local_normal;

void vertex() {
	local = VERTEX;
	local_normal = NORMAL;
}

float dot2(vec2 v) {
	return dot(v, v);
}

float sd_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float sd_ellipse(vec2 p, vec2 r) {
	return (length(p / r) - 1.0) * min(r.x, r.y);
}

float sd_trapezoid(vec2 p, float r1, float r2, float he) {
	vec2 k1 = vec2(r2, he);
	vec2 k2 = vec2(r2 - r1, 2.0 * he);
	p.x = abs(p.x);
	vec2 ca = vec2(p.x - min(p.x, (p.y < 0.0) ? r1 : r2), abs(p.y) - he);
	vec2 cb = p - k1 + k2 * clamp(dot(k1 - p, k2) / dot2(k2), 0.0, 1.0);
	float s = (cb.x < 0.0 && ca.y < 0.0) ? -1.0 : 1.0;
	return s * sqrt(min(dot2(ca), dot2(cb)));
}

float sd_star(vec2 p, float r, float rf) {
	const vec2 k1 = vec2(0.809016994375, -0.587785252292);
	const vec2 k2 = vec2(-0.809016994375, -0.587785252292);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= r;
	vec2 ba = rf * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}

// Lay a colour over `base` where the distance `d` is inside, with a soft edge `aa` wide.
vec3 fill(vec3 base, float d, vec3 colour, float aa) {
	return mix(base, colour, smoothstep(aa, -aa, d));
}

// A shape with a dark outline `w` wide around it.
vec3 shape(vec3 base, float d, vec3 colour, float w, float aa) {
	vec3 c = fill(base, d - w, ink, aa);
	return fill(c, d, colour, aa);
}

vec3 cupcake(vec2 p, float aa) {
	vec3 c = paper;
	p.y += 0.06;
	// The paper case: a trapezoid with a few darker flutes.
	vec2 q = p - vec2(0.0, -0.52);
	float case_d = sd_trapezoid(q, 0.46, 0.7, 0.4);
	vec3 case_col = vec3(0.56, 0.34, 0.92);
	float flutes = smoothstep(0.03, 0.0, abs(fract(q.x * 3.0 + 0.5) - 0.5) - 0.38);
	case_col = mix(case_col, vec3(0.4, 0.22, 0.78), flutes * 0.8);
	c = shape(c, case_d, case_col, 0.07, aa);
	// Three tiers of frosting, each outlined, with a lighter swirl on the upper left.
	vec3 frost = vec3(1.0, 0.56, 0.74);
	vec3 frost_light = vec3(1.0, 0.8, 0.88);
	float t0 = sd_ellipse(p - vec2(0.0, -0.02), vec2(0.8, 0.3));
	float t1 = sd_ellipse(p - vec2(0.0, 0.3), vec2(0.62, 0.27));
	float t2 = sd_ellipse(p - vec2(0.0, 0.58), vec2(0.4, 0.23));
	c = shape(c, t0, mix(frost, frost_light, smoothstep(0.1, -0.35, p.x - p.y * 0.4)), 0.065, aa);
	c = shape(c, t1, mix(frost, frost_light, smoothstep(0.1, -0.3, p.x - p.y * 0.2)), 0.065, aa);
	c = shape(c, t2, mix(frost, frost_light, smoothstep(0.1, -0.25, p.x)), 0.065, aa);
	// The cherry.
	vec2 cp = p - vec2(0.04, 0.9);
	c = shape(c, length(cp) - 0.17, vec3(0.9, 0.12, 0.2), 0.06, aa);
	c = fill(c, length(cp - vec2(-0.06, 0.06)) - 0.05, vec3(1.0, 0.85, 0.85), aa);
	return c;
}

vec3 star(vec2 p, float aa) {
	vec3 c = paper;
	p.y += 0.06;
	float d = sd_star(p, 1.0, 0.5) - 0.1;
	vec3 gold = vec3(1.0, 0.76, 0.08);
	vec3 deep = vec3(0.98, 0.52, 0.04);
	vec3 col = mix(gold, deep, smoothstep(0.1, 1.0, length(p + vec2(0.0, -0.05))) * 0.55);
	c = shape(c, d, col, 0.075, aa);
	// A lighter inner star gives it a little relief.
	float inner = sd_star(p - vec2(-0.03, 0.05), 0.62, 0.5) - 0.06;
	c = fill(c, inner, mix(col, vec3(1.0, 0.92, 0.5), 0.55), aa);
	c = fill(c, length(p - vec2(-0.18, 0.28)) - 0.07, vec3(1.0, 0.98, 0.85), aa);
	return c;
}

vec3 gift(vec2 p, float aa) {
	vec3 c = paper;
	p.y += 0.02;
	vec3 teal = vec3(0.12, 0.74, 0.7);
	vec3 teal_light = vec3(0.3, 0.88, 0.82);
	vec3 red = vec3(0.95, 0.2, 0.3);
	float body = sd_box(p - vec2(0.0, -0.32), vec2(0.7, 0.48), 0.08);
	float lid = sd_box(p - vec2(0.0, 0.3), vec2(0.8, 0.2), 0.07);
	c = shape(c, body, teal, 0.07, aa);
	c = fill(c, body, mix(teal, teal_light, smoothstep(0.1, -0.5, p.x + p.y * 0.5)), aa);
	c = fill(c, max(body, sd_box(p - vec2(0.0, -0.32), vec2(0.15, 0.7), 0.0)), red, aa);
	c = shape(c, lid, teal_light, 0.07, aa);
	c = fill(c, max(lid, sd_box(p - vec2(0.0, 0.3), vec2(0.15, 0.7), 0.0)), red, aa);
	// The bow: two loops and a knot.
	for (int k = -1; k <= 1; k += 2) {
		vec2 lp = p - vec2(float(k) * 0.3, 0.68);
		lp = mat2(vec2(0.88, float(k) * 0.48), vec2(-float(k) * 0.48, 0.88)) * lp;
		float loop = sd_ellipse(lp, vec2(0.3, 0.2));
		c = shape(c, loop, red, 0.06, aa);
		c = fill(c, sd_ellipse(lp, vec2(0.16, 0.08)), paper, aa);
	}
	c = shape(c, length(p - vec2(0.0, 0.58)) - 0.14, red, 0.06, aa);
	return c;
}

vec3 face_colour(vec2 p, int symbol, float aa) {
	if (symbol == 0) {
		return cupcake(p, aa);
	} else if (symbol == 1) {
		return star(p, aa);
	}
	return gift(p, aa);
}

void fragment() {
	// Which way round the drum this point is, from the front, and how far across.
	float beta = atan(local.x, local.z);
	float across = -local.y;
	vec3 col = vec3(0.0);
	float aa = max(fwidth(across), 0.0008) / unit;
	for (int k = 0; k < TAPS; k++) {
		float b = beta + blur * ((float(k) + 0.5) / float(TAPS) - 0.5);
		float fi = floor(b / FACE_ANGLE + 0.5);
		float delta = b - fi * FACE_ANGLE;
		int symbol = int(mod(fi, 3.0) + 0.001);
		vec2 p = vec2(across, delta * radius) / unit;
		vec3 face = face_colour(p, symbol, aa);
		// The seam between faces: a thin dark ridge, with the paper shading a little toward it.
		float edge = abs(delta) * radius;
		float seam = smoothstep(radius * FACE_ANGLE * 0.5 - 0.012, radius * FACE_ANGLE * 0.5 - 0.002, edge);
		face = mix(face * mix(1.0, 0.86, smoothstep(0.1, 0.18, edge)), ink * 1.3, seam);
		col += face;
	}
	col /= float(TAPS);
	// The ends of the drum are brass discs.
	float cap = smoothstep(0.85, 0.95, abs(local_normal.y));
	vec3 brass = vec3(0.78, 0.55, 0.2);
	// A little shade toward each end, so the drum sits in its frame.
	float end_shade = mix(1.0, 0.82, smoothstep(half_width - 0.05, half_width, abs(local.y)));
	ALBEDO = mix(col * end_shade, brass, cap);
	ROUGHNESS = mix(0.38, 0.35, cap);
	METALLIC = cap * 0.9;
	SPECULAR = 0.5;
	EMISSION = col * 0.08 * (1.0 - cap);
}
