shader_type sky;
#include "res://noise.gdshaderinc"
// A sunny blue sky with soft, round cumulus: a gradient from a pale haze at the horizon to a clear blue overhead, and a
// few clouds that are lit white on top and a pale blue-grey underneath.

uniform vec3 top : source_color = vec3(0.1, 0.36, 0.88);
uniform vec3 horizon : source_color = vec3(0.42, 0.72, 0.95);
uniform vec3 ground : source_color = vec3(0.45, 0.62, 0.35);

void sky() {
	vec3 d = EYEDIR;
	float h = clamp(d.y, 0.0, 1.0);
	vec3 col = mix(horizon, top, pow(h, 0.5));
	if (d.y < 0.0) {
		col = mix(horizon, ground, clamp(-d.y * 4.0, 0.0, 1.0));
	} else {
		vec2 uv = d.xz / (d.y + 0.35) * 1.3;
		float c = fbm(uv * 1.15 + vec2(3.0, 1.0));
		float body = smoothstep(0.5, 0.72, c);
		float shade = smoothstep(0.5, 0.95, fbm(uv * 1.15 + vec2(3.0, 1.0) + vec2(0.06, 0.1)));
		vec3 cloud = mix(vec3(1.0, 0.995, 0.97), vec3(0.78, 0.86, 0.95), clamp(shade - body * 0.3 + 0.2, 0.0, 1.0) * 0.7);
		col = mix(col, cloud, body * smoothstep(0.0, 0.25, d.y) * 0.95);
	}
	COLOR = col;
}
