shader_type sky;
#include "res://noise.gdshaderinc"
// A dusk over a moor: indigo overhead, violet in the middle and a low orange glow where the sun has just gone behind the
// hills, with long streaks of cloud lit from underneath and a few faint stars high up.

uniform vec3 zenith : source_color = vec3(0.06, 0.05, 0.22);
uniform vec3 violet : source_color = vec3(0.36, 0.16, 0.5);
uniform vec3 glow : source_color = vec3(1.0, 0.5, 0.26);
uniform vec3 haze : source_color = vec3(0.95, 0.42, 0.48);
// The horizon direction the glow sits on (azimuth in the xz plane).
uniform vec2 glow_dir = vec2(0.45, -0.9);

void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y, 0.0);
	vec2 gd = normalize(glow_dir);
	float toward = max(dot(normalize(d.xz + vec2(0.0001)), gd), 0.0);
	// The glow is widest on the horizon and narrows with height; a wide pink haze reaches all round.
	float band = exp(-h * 5.5);
	vec3 col = mix(violet, zenith, smoothstep(0.08, 0.9, h));
	col = mix(col, haze, band * (0.45 + 0.4 * toward));
	col = mix(col, glow, band * pow(toward, 3.0) * exp(-h * 3.0));
	if (d.y < 0.0) {
		col = mix(col, vec3(0.11, 0.07, 0.17), clamp(-d.y * 6.0, 0.0, 1.0));
	} else {
		// Long streaks of cloud, stretched along the horizon, with a warm lit underside.
		vec2 uv = vec2(d.x, d.z) / (d.y + 0.22) * vec2(0.9, 2.6);
		float c = fbm(uv * 0.9 + vec2(4.0, 1.0));
		float body = smoothstep(0.52, 0.75, c) * smoothstep(0.0, 0.16, d.y) * (1.0 - smoothstep(0.55, 0.9, d.y));
		float under = smoothstep(0.5, 0.95, fbm(uv * 0.9 + vec2(4.0, 1.0) + vec2(0.0, 0.14)));
		vec3 cloud = mix(vec3(1.0, 0.62, 0.45), vec3(0.34, 0.2, 0.5), clamp(under * 0.9 + (d.y - 0.1) * 1.3, 0.0, 1.0));
		cloud = mix(cloud, glow * 1.2, pow(toward, 2.0) * 0.5 * (1.0 - under));
		col = mix(col, cloud, body * 0.9);
		// Stars, faint and only high up.
		float s = dots(d.xz / (d.y + 0.3) * 38.0, 0.28) * smoothstep(0.42, 0.8, d.y) * (1.0 - body);
		col += vec3(0.9, 0.9, 1.0) * s * (0.5 + 0.5 * sin(TIME * 1.7 + d.x * 90.0));
	}
	COLOR = col;
}
