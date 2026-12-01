shader_type sky;
#include "res://noise.gdshaderinc"
// A bright seaside sky: deep blue overhead fading to a pale, warm haze at the horizon, a few round white cumulus clouds that
// drift slowly across it, and below the horizon the same haze the distant sea fades into.

uniform vec3 zenith : source_color = vec3(0.05, 0.32, 0.86);
uniform vec3 upper : source_color = vec3(0.16, 0.5, 0.95);
uniform vec3 horizon : source_color = vec3(0.74, 0.88, 0.97);
uniform vec3 haze : source_color = vec3(0.66, 0.84, 0.95);
uniform float drift_speed = 0.006;

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 col = mix(horizon, upper, smoothstep(0.0, 0.32, h));
	col = mix(col, zenith, smoothstep(0.25, 0.95, h));
	if (h < 0.0) {
		col = mix(horizon, haze, smoothstep(0.0, 0.12, -h));
	} else {
		// Clouds: projected onto a flat layer overhead, so they pile up and flatten toward the horizon.
		vec2 uv = d.xz / (h + 0.28) * 1.1 + vec2(TIME * drift_speed * 12.0, TIME * drift_speed * 4.0);
		float c = fbm(uv * 0.9 + vec2(3.0, 1.0));
		float body = smoothstep(0.52, 0.74, c);
		float shade = smoothstep(0.5, 0.95, fbm(uv * 0.9 + vec2(3.0, 1.0) + vec2(0.05, 0.09)));
		vec3 cloud = mix(vec3(1.0, 1.0, 0.98), vec3(0.74, 0.84, 0.95), clamp(shade - body * 0.25 + 0.15, 0.0, 1.0) * 0.75);
		col = mix(col, cloud, body * smoothstep(0.02, 0.22, h) * 0.95);
	}
	COLOR = col;
}
