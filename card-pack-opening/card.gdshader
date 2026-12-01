shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
// An original card: a rounded frame with a tier-coloured rim, a small creature on a tinted panel and a row of pips
// for the tier. The back is a blue lattice with a spark. Everything is drawn here from shapes, so the card is
// sharp at any size. `face_up` picks the side; the card's own width tween (scale.x) decides what shows when.

uniform float face_up = 0.0;
uniform int creature = 0;
uniform int tier = 0;
uniform vec3 rim_colour : source_color = vec3(0.8);
uniform vec2 card_size = vec2(0.34, 0.476);
uniform float corner = 0.026;
uniform float shine = 0.0;

varying vec2 pos;

void vertex() {
	pos = (UV - vec2(0.5)) * card_size * vec2(1.0, -1.0);
}

float rr(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float circle(vec2 p, vec2 c, float r) { return length(p - c) - r; }

float ellipse(vec2 p, vec2 c, vec2 r) { return (length((p - c) / r) - 1.0) * min(r.x, r.y); }

float seg(vec2 p, vec2 a, vec2 b, float r) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h) - r;
}

float tri(vec2 p, vec2 a, vec2 b, vec2 c) {
	vec2 e0 = b - a; vec2 e1 = c - b; vec2 e2 = a - c;
	vec2 v0 = p - a; vec2 v1 = p - b; vec2 v2 = p - c;
	vec2 pq0 = v0 - e0 * clamp(dot(v0, e0) / dot(e0, e0), 0.0, 1.0);
	vec2 pq1 = v1 - e1 * clamp(dot(v1, e1) / dot(e1, e1), 0.0, 1.0);
	vec2 pq2 = v2 - e2 * clamp(dot(v2, e2) / dot(e2, e2), 0.0, 1.0);
	float s = sign(e0.x * e2.y - e0.y * e2.x);
	vec2 d = min(min(vec2(dot(pq0, pq0), s * (v0.x * e0.y - v0.y * e0.x)),
			vec2(dot(pq1, pq1), s * (v1.x * e1.y - v1.y * e1.x))),
			vec2(dot(pq2, pq2), s * (v2.x * e2.y - v2.y * e2.x)));
	return -sqrt(d.x) * sign(d.y);
}

float star(vec2 p, float r, float inner) {
	// A five-pointed star: r the tip radius, inner the dent radius.
	float an = atan(p.x, p.y);
	float seg_angle = TAU / 5.0;
	float a = mod(an + seg_angle * 0.5, seg_angle) - seg_angle * 0.5;
	vec2 q = length(p) * vec2(cos(abs(a)), sin(abs(a)));
	vec2 tip = vec2(r, 0.0);
	vec2 dent = vec2(inner * cos(seg_angle * 0.5), inner * sin(seg_angle * 0.5));
	vec2 e = dent - tip;
	vec2 w = q - tip;
	float t = clamp(dot(w, e) / dot(e, e), 0.0, 1.0);
	vec2 c = w - e * t;
	float d = length(c);
	return (w.x * e.y - w.y * e.x) > 0.0 ? -d : d;
}

vec3 cover(vec3 base, float d, vec3 col, float px) {
	return mix(base, col, smoothstep(px, -px, d));
}

// Two eyes and a smile on a face centred at c, scaled by s.
vec3 face(vec3 base, vec2 q, vec2 c, float s, float px, float eye_gap, float smile) {
	vec2 e1 = c + vec2(-eye_gap, 0.0) * s;
	vec2 e2 = c + vec2(eye_gap, 0.0) * s;
	base = cover(base, circle(q, e1, 0.105 * s), vec3(0.09, 0.08, 0.13), px);
	base = cover(base, circle(q, e2, 0.105 * s), vec3(0.09, 0.08, 0.13), px);
	base = cover(base, circle(q, e1 + vec2(0.035, 0.04) * s, 0.036 * s), vec3(1.0), px);
	base = cover(base, circle(q, e2 + vec2(0.035, 0.04) * s, 0.036 * s), vec3(1.0), px);
	// the smile: a ring cut to its lower arc
	vec2 sc = c + vec2(0.0, -0.1 * s + smile * 0.05 * s);
	float ring = abs(length((q - sc) * vec2(1.0, 1.25)) - 0.2 * s * (0.6 + smile * 0.4)) - 0.026 * s;
	ring = max(ring, (q.y - (sc.y - 0.02 * s)));
	base = cover(base, ring, vec3(0.09, 0.08, 0.13), px);
	return base;
}

vec3 sparkle(vec3 base, vec2 q, vec2 c, float s, float px, vec3 col) {
	float d1 = seg(q, c - vec2(s, 0.0), c + vec2(s, 0.0), 0.012 * s * 4.0);
	float d2 = seg(q, c - vec2(0.0, s), c + vec2(0.0, s), 0.012 * s * 4.0);
	float body = min(d1, d2);
	return cover(base, body, col, px);
}

// The five creatures, in a panel space of about -1 to 1 across.
vec3 art(vec2 q, vec3 tint, float px) {
	vec3 bg = mix(tint * 0.55 + vec3(0.12), tint * 1.05 + vec3(0.05), smoothstep(-1.2, 1.0, q.y));
	float glint = smoothstep(0.75, 0.0, length(q - vec2(0.0, 0.1)));
	bg += vec3(1.0) * glint * 0.12;
	vec3 c = bg;
	if (creature == 0) {
		// A slime on a mossy stone.
		c = cover(c, ellipse(q, vec2(0.0, -0.78), vec2(0.74, 0.14)), tint * 0.35, px);
		float body = ellipse(q, vec2(0.0, -0.25), vec2(0.62, 0.5));
		body = min(body, circle(q, vec2(0.0, -0.18), 0.5));
		float up = smoothstep(-0.7, 0.4, q.y);
		vec3 sl = mix(vec3(0.36, 0.82, 0.74), vec3(0.62, 0.97, 0.88), up);
		c = cover(c, body + 0.04, vec3(0.2, 0.55, 0.52), px);
		c = cover(c, body, sl, px);
		c = cover(c, ellipse(q, vec2(-0.26, 0.12), vec2(0.13, 0.07)), vec3(1.0), px);
		c = cover(c, circle(q, vec2(-0.42, 0.0), 0.04), vec3(1.0), px);
		c = face(c, q, vec2(0.0, -0.18), 1.2, px, 0.22, 1.0);
		c = cover(c, circle(q, vec2(-0.38, -0.33), 0.07), vec3(1.0, 0.55, 0.62), px);
		c = cover(c, circle(q, vec2(0.38, -0.33), 0.07), vec3(1.0, 0.55, 0.62), px);
	} else if (creature == 1) {
		// A mushroom with a spotted cap.
		c = cover(c, ellipse(q, vec2(0.0, -0.8), vec2(0.7, 0.12)), tint * 0.32, px);
		c = cover(c, rr(q - vec2(0.0, -0.4), vec2(0.27, 0.34), 0.2), vec3(0.98, 0.93, 0.8), px);
		c = cover(c, rr(q - vec2(0.12, -0.4), vec2(0.15, 0.3), 0.12), vec3(0.93, 0.85, 0.7), px);
		float cap = max(circle(q, vec2(0.0, 0.0), 0.82), -(q.y + 0.02));
		cap = max(cap, -(q.y + 0.02));
		vec3 cc = mix(vec3(0.82, 0.18, 0.3), vec3(1.0, 0.42, 0.42), smoothstep(-0.1, 0.8, q.y));
		c = cover(c, cap + 0.035, vec3(0.5, 0.09, 0.2), px);
		c = cover(c, cap, cc, px);
		c = cover(c, circle(q, vec2(-0.32, 0.38), 0.15), vec3(1.0, 0.96, 0.88), px);
		c = cover(c, circle(q, vec2(0.24, 0.5), 0.12), vec3(1.0, 0.96, 0.88), px);
		c = cover(c, circle(q, vec2(0.5, 0.18), 0.1), vec3(1.0, 0.96, 0.88), px);
		c = cover(c, circle(q, vec2(-0.6, 0.12), 0.08), vec3(1.0, 0.96, 0.88), px);
		c = cover(c, circle(q, vec2(0.0, 0.18), 0.09), vec3(1.0, 0.96, 0.88), px);
		c = face(c, q, vec2(0.0, -0.3), 1.0, px, 0.15, 1.0);
	} else if (creature == 2) {
		// An owl on a branch.
		c = cover(c, seg(q, vec2(-0.9, -0.74), vec2(0.9, -0.7), 0.075), vec3(0.42, 0.26, 0.2), px);
		c = cover(c, tri(q, vec2(-0.5, 0.62), vec2(-0.25, 0.4), vec2(-0.66, 0.2)), vec3(0.62, 0.36, 0.3), px);
		c = cover(c, tri(q, vec2(0.5, 0.62), vec2(0.25, 0.4), vec2(0.66, 0.2)), vec3(0.62, 0.36, 0.3), px);
		float body = ellipse(q, vec2(0.0, -0.08), vec2(0.62, 0.72));
		c = cover(c, body + 0.04, vec3(0.38, 0.2, 0.22), px);
		c = cover(c, body, mix(vec3(0.82, 0.5, 0.4), vec3(0.96, 0.68, 0.5), smoothstep(-0.7, 0.6, q.y)), px);
		c = cover(c, ellipse(q, vec2(0.0, -0.3), vec2(0.38, 0.4)), vec3(1.0, 0.9, 0.78), px);
		c = cover(c, ellipse(q, vec2(-0.55, -0.15), vec2(0.17, 0.4)), vec3(0.66, 0.38, 0.32), px);
		c = cover(c, ellipse(q, vec2(0.55, -0.15), vec2(0.17, 0.4)), vec3(0.66, 0.38, 0.32), px);
		for (int i = 0; i < 3; i++) {
			c = cover(c, tri(q, vec2(-0.14 + float(i) * 0.14, -0.2), vec2(-0.07 + float(i) * 0.14, -0.32), vec2(-0.21 + float(i) * 0.14, -0.32)), vec3(0.88, 0.62, 0.5), px);
		}
		c = cover(c, circle(q, vec2(-0.28, 0.2), 0.27), vec3(1.0, 0.95, 0.85), px);
		c = cover(c, circle(q, vec2(0.28, 0.2), 0.27), vec3(1.0, 0.95, 0.85), px);
		c = cover(c, circle(q, vec2(-0.28, 0.2), 0.27) + 0.025, vec3(0.38, 0.2, 0.22), px);
		c = cover(c, circle(q, vec2(0.28, 0.2), 0.27) + 0.025, vec3(0.38, 0.2, 0.22), px);
		c = cover(c, circle(q, vec2(-0.28, 0.2), 0.235), vec3(1.0, 0.95, 0.85), px);
		c = cover(c, circle(q, vec2(0.28, 0.2), 0.235), vec3(1.0, 0.95, 0.85), px);
		c = cover(c, circle(q, vec2(-0.26, 0.18), 0.12), vec3(0.09, 0.08, 0.13), px);
		c = cover(c, circle(q, vec2(0.30, 0.18), 0.12), vec3(0.09, 0.08, 0.13), px);
		c = cover(c, circle(q, vec2(-0.22, 0.23), 0.04), vec3(1.0), px);
		c = cover(c, circle(q, vec2(0.34, 0.23), 0.04), vec3(1.0), px);
		c = cover(c, tri(q, vec2(-0.08, 0.04), vec2(0.08, 0.04), vec2(0.0, -0.12)), vec3(1.0, 0.78, 0.2), px);
	} else if (creature == 3) {
		// A jellyfish drifting through stars.
		c = sparkle(c, q, vec2(-0.7, 0.62), 0.12, px, vec3(1.0, 0.95, 0.7));
		c = sparkle(c, q, vec2(0.72, 0.3), 0.09, px, vec3(1.0, 0.95, 0.7));
		c = sparkle(c, q, vec2(-0.6, -0.5), 0.08, px, vec3(1.0, 0.95, 0.7));
		c = sparkle(c, q, vec2(0.62, -0.62), 0.11, px, vec3(1.0, 0.95, 0.7));
		for (int i = 0; i < 5; i++) {
			float x = -0.42 + float(i) * 0.21;
			float wob = sin(q.y * 7.0 + float(i) * 1.7) * 0.05;
			float d = abs(q.x - x - wob) - 0.04;
			d = max(d, max(q.y - 0.12, -0.78 - q.y));
			c = cover(c, d, vec3(1.0, 0.62, 0.86), px);
		}
		float dome = max(ellipse(q, vec2(0.0, 0.1), vec2(0.7, 0.62)), -(q.y - 0.0) * 0.0 - (q.y + 0.02));
		c = cover(c, dome + 0.04, vec3(0.72, 0.22, 0.6), px);
		c = cover(c, dome, mix(vec3(1.0, 0.52, 0.82), vec3(1.0, 0.82, 0.95), smoothstep(-0.1, 0.65, q.y)), px);
		c = cover(c, ellipse(q, vec2(-0.3, 0.42), vec2(0.17, 0.09)), vec3(1.0, 0.95, 0.98), px);
		c = face(c, q, vec2(0.0, 0.12), 1.15, px, 0.24, 1.0);
	} else {
		// A star king with a crown, in front of golden rays.
		float ang = atan(q.x, q.y);
		float rays = smoothstep(-0.15, 0.15, sin(ang * 9.0));
		c = mix(c, c + vec3(0.3, 0.2, 0.0) * smoothstep(1.4, 0.2, length(q)), rays * 0.9);
		float s = star(q - vec2(0.0, -0.02), 0.95, 0.5);
		c = cover(c, s + 0.045, vec3(0.78, 0.36, 0.04), px);
		c = cover(c, s, mix(vec3(1.0, 0.78, 0.16), vec3(1.0, 0.95, 0.5), smoothstep(-0.4, 0.8, q.y)), px);
		c = face(c, q, vec2(0.0, -0.1), 1.2, px, 0.2, 1.0);
		// crown
		float crown = rr(q - vec2(0.0, 0.62), vec2(0.28, 0.07), 0.03);
		crown = min(crown, tri(q, vec2(-0.28, 0.66), vec2(-0.16, 0.66), vec2(-0.3, 0.92)));
		crown = min(crown, tri(q, vec2(-0.14, 0.66), vec2(0.14, 0.66), vec2(0.0, 0.98)));
		crown = min(crown, tri(q, vec2(0.16, 0.66), vec2(0.28, 0.66), vec2(0.3, 0.92)));
		c = cover(c, crown + 0.03, vec3(0.5, 0.1, 0.3), px);
		c = cover(c, crown, vec3(0.9, 0.2, 0.5), px);
		c = cover(c, circle(q, vec2(0.0, 0.62), 0.045), vec3(1.0, 0.95, 0.5), px);
		c = sparkle(c, q, vec2(-0.78, 0.5), 0.11, px, vec3(1.0, 0.98, 0.8));
		c = sparkle(c, q, vec2(0.8, -0.3), 0.1, px, vec3(1.0, 0.98, 0.8));
		c = sparkle(c, q, vec2(0.7, 0.72), 0.07, px, vec3(1.0, 0.98, 0.8));
	}
	return c;
}

vec3 back_art(vec2 p, float px) {
	vec3 navy = vec3(0.07, 0.1, 0.32);
	vec3 c = navy;
	// a lattice of diamonds
	vec2 g = (p + vec2(0.0, 0.0)) * 22.0;
	vec2 f = abs(fract(vec2(g.x + g.y, g.x - g.y) * 0.5) - 0.5);
	float line = smoothstep(0.43, 0.5, max(f.x, f.y));
	c = mix(c, vec3(0.2, 0.35, 0.75), line * 0.8);
	// a big four-point spark in the middle
	float r = length(p * vec2(1.0, 0.72));
	c = mix(c, vec3(0.08, 0.14, 0.42), smoothstep(0.17, 0.15, r) );
	float s1 = abs(p.x) * 6.0 + abs(p.y) * 1.2;
	float spark = min(abs(p.x) * 7.0 + abs(p.y) * 2.4, abs(p.y) * 7.0 + abs(p.x) * 2.4);
	float spark_d = (spark - 0.65) * 0.1;
	c = mix(c, vec3(1.0, 0.85, 0.45), smoothstep(px, -px, spark_d));
	c = mix(c, vec3(0.1, 0.16, 0.45), smoothstep(px, -px, circle(p, vec2(0.0), 0.022)));
	return c;
}

void fragment() {
	vec2 p = pos;
	float px = length(fwidth(p)) * 0.8;
	float d0 = rr(p, card_size * 0.5, corner);
	vec3 col;
	float rough = 0.45;
	float metal = 0.0;
	float emit = 0.0;
	if (face_up > 0.5) {
		vec3 rim = rim_colour;
		vec3 base = vec3(0.97, 0.94, 0.88);
		col = base;
		// the rim: a band in the tier's colour with a soft light edge and a dark inner line
		float inside = -d0;
		vec3 rim_shade = rim * (0.78 + 0.35 * smoothstep(-0.2, 0.2, p.y));
		col = mix(col, rim_shade, smoothstep(0.024 + px, 0.024 - px, inside));
		col = mix(col, rim * 0.3, smoothstep(px, -px, abs(inside - 0.0245) - 0.0016));
		// the art panel
		vec2 pc = vec2(0.0, 0.04);
		vec2 half_panel = vec2(0.132, 0.162);
		float dp = rr(p - pc, half_panel, 0.02);
		col = mix(col, rim * 0.28, smoothstep(px, -px, dp - 0.006));
		vec2 q = (p - pc) / half_panel.x;
		col = mix(col, art(q, rim, px / half_panel.x), smoothstep(px, -px, dp));
		// the bottom plate with the tier pips
		float plate = rr(p - vec2(0.0, -0.195), vec2(0.108, 0.02), 0.015);
		col = mix(col, rim * 0.3, smoothstep(px, -px, plate));
		for (int i = 0; i < 5; i++) {
			if (i <= tier) {
				float x = (float(i) - float(tier) * 0.5) * 0.04;
				col = mix(col, vec3(1.0, 0.97, 0.9), smoothstep(px, -px, circle(p, vec2(x, -0.195), 0.0125)));
			}
		}
		rough = 0.38;
		metal = 0.0;
		// a thin top highlight
		emit = 0.0;
		ALBEDO = col * 0.5;
		EMISSION = col * (0.03 + 0.3 * shine);
	} else {
		col = vec3(0.92, 0.88, 0.8);
		float inside = -d0;
		col = mix(col, vec3(0.09, 0.14, 0.4), smoothstep(0.02 + px, 0.02 - px, inside));
		vec3 art_col = back_art(p, px);
		float dp = rr(p, card_size * 0.5 - vec2(0.03), corner * 0.5);
		col = mix(col, art_col, smoothstep(px, -px, dp));
		col = mix(col, vec3(1.0, 0.85, 0.45), smoothstep(px, -px, abs(dp + 0.0) - 0.0025));
		ALBEDO = col;
		EMISSION = col * 0.22;
	}
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.5;
}
