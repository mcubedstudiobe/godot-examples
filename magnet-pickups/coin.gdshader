shader_type spatial;
// A gold coin: a raised rim, a recessed face with a star on it, and a glint that sweeps across
// the face every couple of seconds. `charge` (0 to 1) makes it burn brighter while the magnet has it.

uniform vec3 gold : source_color = vec3(1.0, 0.74, 0.22);
uniform vec3 deep : source_color = vec3(0.62, 0.3, 0.04);
uniform float phase = 0.0;
uniform float charge = 0.0;

varying vec3 local;

void vertex() {
	local = VERTEX;
}

float star(vec2 p) {
	float a = atan(p.y, p.x);
	float k = pow(0.5 + 0.5 * cos(5.0 * a), 3.0);
	float r = mix(0.05, 0.13, k);
	return 1.0 - smoothstep(r - 0.012, r + 0.012, length(p));
}

void fragment() {
	float r = length(local.xz);
	bool face = abs(local.y) > 0.02 && r < 0.2;
	float raised = 0.0;
	if (face) {
		raised = max(star(local.xz), smoothstep(0.015, 0.0, abs(r - 0.165)));
	}
	// The star and the ring stand proud: tilt the normal along the edges of the raised parts.
	vec2 slope = vec2(dFdx(raised), dFdy(raised));
	NORMAL = normalize(NORMAL + vec3(-slope.x, -slope.y, 0.0) * 6.0);
	vec3 base = mix(deep, gold, 0.55 + 0.45 * smoothstep(0.0, 0.26, r));
	base = mix(base, gold * 1.15, raised);
	ALBEDO = base * (face && raised < 0.5 ? 0.8 : 1.0);
	METALLIC = 0.85;
	ROUGHNESS = mix(0.38, 0.22, raised);
	// The glint: a bright diagonal band that slides across the face, once in a while.
	float t = fract(TIME * 0.45 + phase);
	float sweep = smoothstep(0.22, 0.0, abs((local.x + local.z) * 1.6 - (t * 3.4 - 1.5)));
	EMISSION = gold * (0.05 + 0.6 * charge) + vec3(1.0, 0.95, 0.75) * sweep * 0.9 * (face ? 1.0 : 0.5);
}
