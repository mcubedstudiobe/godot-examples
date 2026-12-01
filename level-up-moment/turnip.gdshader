shader_type spatial;
#include "res://noise.gdshaderinc"
// A turnip bulb: purple on the shoulders fading to cream, a few faint ridges, and a soft rim so it reads against the
// bed. `radius` turns the local height into bulb radii, so a giant turnip is the same shape as a small one.

uniform float radius = 0.15;
uniform float seed_value = 1.0;
uniform vec3 purple : source_color = vec3(0.62, 0.24, 0.56);
uniform vec3 deep : source_color = vec3(0.44, 0.15, 0.42);
uniform vec3 cream : source_color = vec3(0.97, 0.92, 0.8);

varying float h;
varying vec3 local;

void vertex() {
	h = VERTEX.y / radius;
	local = VERTEX / radius;
}

void fragment() {
	float ridge = 0.5 + 0.5 * sin(atan(local.z, local.x) * 7.0 + seed_value);
	float n = fbm(local.xy * 3.0 + seed_value + local.zz * 2.0);
	float shoulder = smoothstep(1.05, 1.72, h + (n - 0.5) * 0.3);
	vec3 col = mix(cream, purple, shoulder);
	col = mix(col, deep, smoothstep(1.55, 1.9, h) * 0.8);
	col *= 0.93 + 0.1 * ridge * shoulder;
	col *= 0.95 + 0.1 * n;
	ALBEDO = col;
	ROUGHNESS = 0.55;
	SPECULAR = 0.45;
	RIM = 0.4;
	RIM_TINT = 0.5;
}
