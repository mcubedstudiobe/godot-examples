shader_type sky;
// The sunset sky over a cliff path: a peach horizon rising through rose to violet, a low sun at the far end of the path with a wide halo, long cloud
// bands lit warm from underneath, and, below the horizon, a pale valley haze with the sun's glitter on a distant sea. Nothing here is a drop: past
// the edge of the ledge the eye only finds haze.

uniform vec3 horizon_colour : source_color = vec3(1.0, 0.66, 0.42);
uniform vec3 mid_colour : source_color = vec3(0.92, 0.42, 0.5);
uniform vec3 zenith_colour : source_color = vec3(0.3, 0.2, 0.5);
uniform vec3 haze_colour : source_color = vec3(0.98, 0.72, 0.6);
uniform vec3 deep_haze_colour : source_color = vec3(0.7, 0.5, 0.62);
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
	vec3 sd = normalize(sun_direction);
	float ang = acos(clamp(dot(d, sd), -1.0, 1.0));
	vec3 col;
	if (d.y >= 0.0) {
		float up = clamp(d.y, 0.0, 1.0);
		col = mix(horizon_colour, mid_colour, smoothstep(0.0, 0.22, up));
		col = mix(col, zenith_colour, smoothstep(0.12, 0.85, up));
		col += sun_colour * (smoothstep(0.075, 0.05, ang) * 1.6 + exp(-ang * 5.0) * 0.6 + exp(-ang * 1.6) * 0.14);
		vec2 c = vec2(atan(d.x, -d.z) * 2.2, d.y * 7.0);
		float cloud = smoothstep(0.52, 0.8, fbm2(c * vec2(1.0, 3.2) + vec2(3.0, 1.0))) * smoothstep(0.02, 0.12, up) * smoothstep(0.7, 0.3, up);
		vec3 lit = mix(vec3(0.95, 0.5, 0.5), vec3(1.0, 0.78, 0.55), exp(-ang * 1.8));
		col = mix(col, lit, cloud * 0.7);
	} else {
		// Below the horizon: haze that deepens a little with distance down, and the sun's glitter on the water in a column under the sun.
		float down = clamp(-d.y, 0.0, 1.0);
		col = mix(horizon_colour * 0.98, haze_colour, smoothstep(0.0, 0.04, down));
		col = mix(col, deep_haze_colour, smoothstep(0.05, 0.6, down));
		float lateral = atan(d.x, -d.z) - atan(sd.x, -sd.z);
		float glitter = exp(-lateral * lateral * 60.0) * exp(-down * 14.0) * (0.35 + 0.65 * vnoise2(vec2(d.x * 90.0, d.y * 380.0)));
		col += sun_colour * glitter * 0.9;
		col += sun_colour * exp(-ang * 3.0) * 0.18;
	}
	COLOR = col;
}
