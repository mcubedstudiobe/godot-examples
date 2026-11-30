shader_type spatial;
#include "res://noise.gdshaderinc"
// Mossy forest floor: dark teal-green with violet patches, a few glowing flecks, a soft bump and
// a darkening far from the path so the eye stays on it.

uniform vec3 moss_a : source_color = vec3(0.05, 0.2, 0.17);
uniform vec3 moss_b : source_color = vec3(0.12, 0.32, 0.2);
uniform vec3 violet : source_color = vec3(0.1, 0.07, 0.2);
uniform vec3 fleck : source_color = vec3(0.3, 0.9, 0.9);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	float broad = fbm(p * 0.07);
	float mid = fbm(p * 0.6 + 4.0);
	float fine = vnoise(p * 6.0);
	vec3 col = mix(moss_a, moss_b, smoothstep(0.3, 0.75, mid));
	col = mix(col, violet, smoothstep(0.45, 0.7, broad) * 0.8);
	col *= 0.8 + 0.4 * fine;
	ALBEDO = col;
	float fl = dots(p * 2.2, 0.12) * (0.5 + 0.5 * sin(TIME * 0.7 + hash21(floor(p * 2.2)) * 20.0));
	EMISSION = fleck * fl * 0.5;
	ROUGHNESS = 0.95;
	float e = 0.08;
	float hx = fbm((p + vec2(e, 0.0)) * 1.8) - fbm((p - vec2(e, 0.0)) * 1.8);
	float hz = fbm((p + vec2(0.0, e)) * 1.8) - fbm((p - vec2(0.0, e)) * 1.8);
	NORMAL = normalize(NORMAL + vec3(hx, 0.0, hz) * 0.35);
}
