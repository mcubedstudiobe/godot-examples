shader_type sky;
// A New Year's Eve night over a city: deep blue overhead, a lighter teal-violet band toward the horizon with a warm glow where the streets
// are, and sparse stars that are only there for a looking-up camera to find. Nothing here moves.

uniform vec3 zenith : source_color = vec3(0.012, 0.02, 0.07);
uniform vec3 mid : source_color = vec3(0.03, 0.06, 0.17);
uniform vec3 horizon : source_color = vec3(0.12, 0.13, 0.3);
uniform vec3 glow_colour : source_color = vec3(0.95, 0.5, 0.25);
uniform float glow_amount = 0.32;

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float up = clamp(d.y, 0.0, 1.0);
	vec3 col = mix(horizon, mid, smoothstep(0.0, 0.28, up));
	col = mix(col, zenith, smoothstep(0.2, 0.85, up));
	// The city's glow hugs the horizon.
	col += glow_colour * glow_amount * pow(1.0 - up, 6.0) * 0.55;
	// Stars: one chance per small cell of the sky, a few of them bright.
	vec3 cell = floor(d * 90.0);
	float h = hash13(cell);
	vec3 centre = (cell + 0.5) / 90.0;
	float near = smoothstep(0.0035, 0.0008, length(d - normalize(centre)));
	float twinkle = 0.55 + 0.45 * hash13(cell + 7.0);
	float star = step(0.985, h) * near * twinkle * smoothstep(0.02, 0.25, up);
	col += vec3(0.8, 0.88, 1.0) * star * 0.9;
	COLOR = col;
}
