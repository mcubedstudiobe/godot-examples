shader_type spatial;
#include "res://noise.gdshaderinc"
// Mossy forest floor: blue-green moss in soft patches, a little violet in the hollows, glowing
// flecks, and a soft bump. Darker far from the path so the eye stays on it.

uniform vec3 moss_a : source_color = vec3(0.04, 0.26, 0.3);
uniform vec3 moss_b : source_color = vec3(0.14, 0.5, 0.4);
uniform vec3 moss_c : source_color = vec3(0.07, 0.34, 0.5);
uniform vec3 violet : source_color = vec3(0.14, 0.12, 0.34);
uniform vec3 fleck : source_color = vec3(0.4, 1.0, 0.95);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	float broad = fbm(p * 0.07);
	float mid = fbm(p * 0.45 + 4.0);
	float patch = fbm(p * 1.3 + 11.0);
	float fine = vnoise(p * 7.0);
	vec3 col = mix(moss_a, moss_b, smoothstep(0.3, 0.7, mid));
	col = mix(col, moss_c, smoothstep(0.4, 0.75, broad) * 0.7);
	col = mix(col, moss_b * 1.15, smoothstep(0.55, 0.8, patch) * 0.4);
	col = mix(col, violet, smoothstep(0.62, 0.8, fbm(p * 0.1 + 30.0)) * 0.5);
	col *= 0.85 + 0.3 * fine;
	ALBEDO = col;
	float fl = dots(p * 2.2, 0.12) * (0.5 + 0.5 * sin(TIME * 0.7 + hash21(floor(p * 2.2)) * 20.0));
	EMISSION = fleck * fl * 0.45;
	ROUGHNESS = 0.95;
	float e = 0.08;
	float hx = fbm((p + vec2(e, 0.0)) * 1.8) - fbm((p - vec2(e, 0.0)) * 1.8);
	float hz = fbm((p + vec2(0.0, e)) * 1.8) - fbm((p - vec2(0.0, e)) * 1.8);
	NORMAL = normalize(NORMAL + vec3(hx, 0.0, hz) * 0.35);
}
