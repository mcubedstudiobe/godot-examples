shader_type sky;
#include "res://noise.gdshaderinc"
// A low autumn sun seen through a forest: bright gold haze near the horizon, a warmer amber higher up, a soft glow to the
// left where the sun sits behind the trunks, and a few long streaks of lit cloud.

uniform vec3 horizon : source_color = vec3(1.0, 0.8, 0.5);
uniform vec3 mid : source_color = vec3(0.95, 0.58, 0.3);
uniform vec3 high : source_color = vec3(0.34, 0.2, 0.18);
uniform vec3 sun : source_color = vec3(1.0, 0.93, 0.7);
uniform vec2 sun_dir = vec2(-0.8, -0.6);

void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y, 0.0);
	vec2 sd = normalize(sun_dir);
	float toward = max(dot(normalize(d.xz + vec2(0.0001)), sd), 0.0);
	vec3 col = mix(horizon, mid, smoothstep(0.0, 0.35, h));
	col = mix(col, high, smoothstep(0.25, 0.95, h));
	float glow = pow(toward, 4.0) * exp(-h * 3.0);
	col = mix(col, sun, glow * 0.75);
	if (d.y < 0.0) {
		col = mix(horizon * 0.8, vec3(0.2, 0.12, 0.06), clamp(-d.y * 4.0, 0.0, 1.0));
	} else {
		vec2 uv = vec2(d.x, d.z) / (d.y + 0.25) * vec2(0.8, 2.2);
		float c = fbm(uv * 0.9 + vec2(2.0, 5.0));
		float body = smoothstep(0.5, 0.78, c) * smoothstep(0.02, 0.18, d.y) * (1.0 - smoothstep(0.5, 0.85, d.y));
		col = mix(col, mix(vec3(1.0, 0.72, 0.42), vec3(0.8, 0.38, 0.22), h), body * 0.55);
	}
	COLOR = col;
}
