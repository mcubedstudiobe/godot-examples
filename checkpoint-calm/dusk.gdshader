shader_type sky;
// The dusk sky: peach at the horizon rising through rose to indigo, a low sun behind the far end of the course with a wide halo, and a few
// long bands of cloud lit warm from underneath.

uniform vec3 horizon_colour : source_color = vec3(1.0, 0.62, 0.42);
uniform vec3 mid_colour : source_color = vec3(0.86, 0.38, 0.5);
uniform vec3 zenith_colour : source_color = vec3(0.2, 0.15, 0.4);
uniform vec3 sun_direction = vec3(0.1, 0.1, -0.99);
uniform vec3 sun_colour : source_color = vec3(1.0, 0.82, 0.55);

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x), mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm2(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise2(p);
		p = p * 2.03 + vec2(11.3, 5.7);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float up = clamp(d.y, 0.0, 1.0);
	vec3 col = mix(horizon_colour, mid_colour, smoothstep(0.0, 0.22, up));
	col = mix(col, zenith_colour, smoothstep(0.12, 0.85, up));
	vec3 sd = normalize(sun_direction);
	float ang = acos(clamp(dot(d, sd), -1.0, 1.0));
	col += sun_colour * (smoothstep(0.075, 0.05, ang) * 1.6 + exp(-ang * 5.0) * 0.6 + exp(-ang * 1.6) * 0.14);
	// Cloud bands: stretched along the horizon, brighter and warmer near the sun, soft-edged.
	vec2 c = vec2(atan(d.x, -d.z) * 2.2, d.y * 7.0);
	float cloud = smoothstep(0.52, 0.8, fbm2(c * vec2(1.0, 3.2) + vec2(3.0, 1.0))) * smoothstep(0.02, 0.12, up) * smoothstep(0.7, 0.3, up);
	vec3 lit = mix(vec3(0.95, 0.5, 0.5), vec3(1.0, 0.78, 0.55), exp(-ang * 1.8));
	col = mix(col, lit, cloud * 0.7);
	COLOR = col;
}
