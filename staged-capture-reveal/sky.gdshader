shader_type sky;
#include "res://noise.gdshaderinc"
// A misty early morning: blue-lilac overhead, a pale warm haze along the horizon and a low sun glowing behind the trees on the
// right. A few long, soft streaks of cloud catch the glow. The sun is a soft glow, never a hard disc, and nothing in the sky
// goes brighter than the haze.

uniform vec3 top : source_color = vec3(0.34, 0.5, 0.82);
uniform vec3 middle : source_color = vec3(0.64, 0.78, 0.94);
uniform vec3 haze : source_color = vec3(0.93, 0.9, 0.84);
uniform vec3 glow : source_color = vec3(1.0, 0.8, 0.54);
uniform vec3 sun_direction = vec3(0.5, 0.17, -0.85);

void sky() {
	vec3 d = EYEDIR;
	float h = clamp(d.y, 0.0, 1.0);
	vec3 col = mix(haze, middle, smoothstep(0.0, 0.22, h));
	col = mix(col, top, smoothstep(0.18, 0.85, h));
	vec3 sun = normalize(sun_direction);
	float toward = max(dot(d, sun), 0.0);
	col += glow * (pow(toward, 5.0) * 0.5 + pow(toward, 36.0) * 0.55) * (1.0 - 0.55 * smoothstep(0.0, 0.5, h));
	if (d.y > 0.02) {
		vec2 uv = d.xz / (d.y + 0.25) * 0.9;
		float streak = fbm(vec2(uv.x * 0.9, uv.y * 3.4) + vec2(4.0, 2.0));
		float body = smoothstep(0.52, 0.78, streak) * smoothstep(0.03, 0.3, d.y);
		vec3 cloud = mix(vec3(0.97, 0.9, 0.84), vec3(0.8, 0.84, 0.94), smoothstep(0.1, 0.8, h));
		cloud += glow * pow(toward, 6.0) * 0.25;
		col = mix(col, cloud, body * 0.7);
	}
	if (d.y < 0.0) {
		col = mix(haze, vec3(0.55, 0.64, 0.5), clamp(-d.y * 5.0, 0.0, 1.0));
	}
	COLOR = col;
}
