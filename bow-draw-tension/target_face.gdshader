shader_type spatial;
#include "res://noise.gdshaderinc"
// A painted archery target: a coil of straw (the boss) under rings of paint, white outside, then black, blue, red and a gold
// bullseye. The disc is a cylinder, so its top face (local y) carries the rings: uv is the cap's own circle.

uniform float rings = 5.0;
uniform vec3 straw : source_color = vec3(0.8, 0.6, 0.24);

varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	float r = length(lpos.xz);
	// Ring index from the outside in, over a radius of 0.5 (the mesh is scaled to the target's real size).
	float t = r / 0.5;
	vec3 paint;
	if (t > 0.96) {
		paint = straw;
	} else if (t > 0.8) {
		paint = vec3(0.96, 0.94, 0.88);
	} else if (t > 0.6) {
		paint = vec3(0.1, 0.1, 0.12);
	} else if (t > 0.4) {
		paint = vec3(0.12, 0.42, 0.85);
	} else if (t > 0.2) {
		paint = vec3(0.9, 0.16, 0.14);
	} else {
		paint = vec3(1.0, 0.8, 0.18);
	}
	// A thin lighter line between rings, like the edge of the paint.
	float line = 0.0;
	for (int i = 0; i < 5; i++) {
		float ring_edge = 0.2 * float(i + 1);
		line = max(line, smoothstep(0.012, 0.004, abs(t - ring_edge)));
	}
	float coil = vnoise(vec2(atan(lpos.z, lpos.x) * 14.0, r * 60.0));
	vec3 tex = mix(paint, paint * (0.8 + 0.3 * coil), 0.8);
	tex = mix(tex, tex * 1.15 + 0.05, line * 0.5);
	ALBEDO = tex;
	ROUGHNESS = 0.9;
	SPECULAR = 0.12;
}
