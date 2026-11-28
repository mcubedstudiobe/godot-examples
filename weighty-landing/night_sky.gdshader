shader_type spatial;
render_mode unshaded, fog_disabled;
#include "res://noise.gdshaderinc"
// What the window looks at: a deep blue night with stars that twinkle, a big soft moon, and a row of
// rooftops with a few lit windows. A flat picture, drawn in the shader.

uniform vec3 top_colour : source_color = vec3(0.012, 0.025, 0.08);
uniform vec3 horizon_colour : source_color = vec3(0.05, 0.11, 0.24);
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xy;
	float t = clamp((p.y - 1.0) / 6.0, 0.0, 1.0);
	vec3 sky = mix(horizon_colour, top_colour, pow(t, 0.7));
	// Stars.
	vec2 cell = floor(p * 9.0);
	vec2 local = fract(p * 9.0) - 0.5;
	float h = hash21(cell);
	vec2 jitter = (vec2(hash21(cell + 5.3), hash21(cell + 9.1)) - 0.5) * 0.6;
	float twinkle = 0.65 + 0.35 * sin(TIME * (1.5 + h * 3.0) + h * 40.0);
	float star = smoothstep(0.07, 0.0, length(local - jitter)) * step(0.82, h) * twinkle;
	sky += vec3(0.8, 0.88, 1.0) * star * smoothstep(1.8, 3.5, p.y);
	// The moon: a pale disc with a wide glow and a few darker seas.
	vec2 m = p - vec2(2.9, 4.4);
	float d = length(m);
	float disc = smoothstep(0.52, 0.5, d);
	float seas = fbm(m * 3.2 + 4.0);
	vec3 moon = mix(vec3(0.95, 0.96, 0.9), vec3(0.72, 0.76, 0.8), smoothstep(0.45, 0.65, seas) * 0.7);
	sky += vec3(0.25, 0.35, 0.6) * exp(-d * 1.6) * 0.8;
	sky = mix(sky, moon, disc);
	// Rooftops along the bottom.
	float roof = 1.5 + 0.35 * floor(vnoise(vec2(floor(p.x * 1.6), 3.0)) * 4.0) * 0.5 + 0.12 * sin(floor(p.x * 1.6) * 1.7);
	float building = step(p.y, roof);
	vec2 wcell = floor(vec2(p.x * 7.0, p.y * 7.0));
	float lit = step(0.78, hash21(wcell + 11.0)) * step(0.3, fract(p.x * 7.0)) * step(fract(p.x * 7.0), 0.7) * step(0.3, fract(p.y * 7.0)) * step(fract(p.y * 7.0), 0.7);
	vec3 house = vec3(0.025, 0.04, 0.09) + vec3(0.9, 0.6, 0.25) * lit * 0.8;
	sky = mix(sky, house, building);
	ALBEDO = sky;
}
