shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
// Marks drawn in the sand, on a flat quad laid over the beach: a spiral, a hopscotch grid, a sun with rays, or a footprint.
// They read as damp, darker lines with soft edges (alpha-blended over the sand shader's own colour). UV runs 0..1 over the quad.

uniform int shape = 0;
uniform vec3 line_colour : source_color = vec3(0.58, 0.44, 0.27);
uniform float strength = 0.75;

float segment(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

void fragment() {
	vec2 p = UV - 0.5;
	float w = 0.016;
	float mask = 0.0;
	if (shape == 0) {
		// An Archimedean spiral: distance to the nearest arm of r = k * (angle + turns).
		float r = length(p) * 2.0;
		float a = atan(p.y, p.x) / TAU;
		float d = abs(fract(r * 3.2 - a) - 0.5) / 3.2;
		mask = smoothstep(w * 1.4, w * 0.5, d) * smoothstep(0.98, 0.9, r);
	} else if (shape == 1) {
		// A hopscotch grid: two columns of squares at the foot, then single squares up the middle.
		float d = 1.0;
		for (int i = 0; i < 6; i++) {
			float y = -0.42 + float(i) * 0.168;
			d = min(d, segment(p, vec2(-0.17, y), vec2(0.17, y)));
		}
		d = min(d, segment(p, vec2(-0.17, -0.42), vec2(-0.17, 0.42)));
		d = min(d, segment(p, vec2(0.17, -0.42), vec2(0.17, 0.42)));
		d = min(d, segment(p, vec2(0.0, -0.42), vec2(0.0, -0.09)));
		mask = smoothstep(w, w * 0.4, d);
	} else if (shape == 2) {
		// A sun: a ring with rays.
		float r = length(p);
		float ring = smoothstep(w, w * 0.4, abs(r - 0.17));
		float a = atan(p.y, p.x);
		float rays = smoothstep(w * 1.2, w * 0.4, abs(fract(a / TAU * 12.0 + 0.5) - 0.5) * r * TAU / 12.0) * step(0.26, r) * step(r, 0.46);
		mask = max(ring, rays);
	} else {
		// A footprint: a sole, a heel and five toes.
		vec2 q = vec2(p.x * 2.2, p.y);
		float sole = smoothstep(0.17, 0.12, length((q - vec2(0.0, -0.05)) * vec2(1.0, 0.8)));
		float heel = smoothstep(0.1, 0.07, length((q - vec2(0.0, 0.3)) * vec2(1.3, 0.95)));
		float toes = 0.0;
		for (int i = 0; i < 5; i++) {
			float t = float(i) / 4.0;
			vec2 c = vec2(mix(-0.1, 0.1, t), -0.27 - 0.06 * (1.0 - abs(t - 0.5) * 2.0) + 0.03 * t);
			toes = max(toes, smoothstep(0.036, 0.026, length(q - c)));
		}
		mask = max(max(sole, heel), toes);
	}
	ALBEDO = line_colour;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	ALPHA = mask * strength;
}
