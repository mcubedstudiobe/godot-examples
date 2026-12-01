shader_type spatial;
// A six-sided die with round corners: a tinted body and dark round pips, drawn from the model-space position and the
// face the surface is on, so there is no texture.

uniform vec3 body : source_color = vec3(0.9, 0.2, 0.25);
uniform vec3 pip : source_color = vec3(0.98, 0.95, 0.9);
uniform float half_size = 0.07;

varying vec3 lp;
varying vec3 ln;

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}

float pips(vec2 p, int n) {
	// p in -1..1 across the face; n pips laid out as on a die
	float r = 0.2;
	float d = 9.0;
	vec2 a = vec2(0.5, 0.5);
	if (n % 2 == 1) { d = min(d, length(p) - r); }
	if (n >= 2) { d = min(d, min(length(p - vec2(-a.x, a.y)) - r, length(p - vec2(a.x, -a.y)) - r)); }
	if (n >= 4) { d = min(d, min(length(p - vec2(a.x, a.y)) - r, length(p - vec2(-a.x, -a.y)) - r)); }
	if (n == 6) { d = min(d, min(length(p - vec2(-a.x, 0.0)) - r, length(p - vec2(a.x, 0.0)) - r)); }
	return d;
}

void fragment() {
	vec3 an = abs(ln);
	vec2 p;
	int n;
	if (an.x > an.y && an.x > an.z) { p = lp.zy / half_size; n = ln.x > 0.0 ? 3 : 4; }
	else if (an.y > an.z) { p = lp.xz / half_size; n = ln.y > 0.0 ? 1 : 6; }
	else { p = lp.xy / half_size; n = ln.z > 0.0 ? 2 : 5; }
	float d = pips(p, n);
	float px = length(fwidth(p)) * 0.8;
	float hole = smoothstep(px, -px, d);
	vec3 col = mix(body, pip, hole);
	ALBEDO = col;
	ROUGHNESS = mix(0.25, 0.5, hole);
	SPECULAR = 0.6;
	EMISSION = col * 0.06;
}
