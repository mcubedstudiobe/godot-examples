shader_type sky;
#include "res://noise.gdshaderinc"
// Dusk: a hot band on the horizon, magenta above it and deep indigo overhead, a low glow where the
// sun went down, soft clouds lit from below, and the first few stars.

uniform vec3 sun_direction = vec3(-0.3, 0.1, -1.0);
uniform vec3 horizon_colour : source_color = vec3(1.0, 0.42, 0.22);
uniform vec3 middle_colour : source_color = vec3(0.62, 0.18, 0.46);
uniform vec3 top_colour : source_color = vec3(0.04, 0.05, 0.22);
uniform vec3 below_colour : source_color = vec3(0.05, 0.03, 0.12);

void sky() {
	vec3 dir = normalize(EYEDIR);
	vec3 sun = normalize(sun_direction);
	float h = dir.y;
	float up = clamp(h, 0.0, 1.0);
	vec3 col = mix(horizon_colour, middle_colour, smoothstep(0.0, 0.2, up));
	col = mix(col, top_colour, smoothstep(0.12, 0.75, up));
	col = mix(col, below_colour, smoothstep(0.0, -0.25, h));
	float s = max(dot(dir, sun), 0.0);
	col += vec3(1.0, 0.55, 0.25) * pow(s, 10.0) * 0.85 + vec3(1.0, 0.8, 0.5) * pow(s, 90.0) * 1.6;
	// Clouds: two layers of noise on a flat sky, lit warm from below near the sun.
	vec2 uv = dir.xz / (h + 0.32) * 0.8;
	float c = fbm(uv * 1.7 + vec2(TIME * 0.004, 0.0));
	float cloud = smoothstep(0.5, 0.82, c) * smoothstep(0.0, 0.12, h) * smoothstep(0.9, 0.3, h);
	vec3 cloud_col = mix(vec3(0.35, 0.16, 0.42), vec3(1.0, 0.55, 0.38), pow(s, 2.0));
	col = mix(col, cloud_col, cloud * 0.8);
	// Stars, only up high and only away from clouds.
	vec2 sp = dir.xz / (abs(h) + 0.2) * 38.0;
	float star = step(0.992, hash21(floor(sp))) * smoothstep(0.35, 0.8, h) * (1.0 - cloud);
	col += vec3(0.85, 0.9, 1.0) * star * 0.9;
	COLOR = col;
}
