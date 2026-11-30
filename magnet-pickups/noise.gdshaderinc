// Small value-noise helpers shared by the ground, path, grass and mushroom shaders.

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
			mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return v;
}

// 1 in the middle of a cell's dot, falling to 0 at its edge; one dot per cell at a random place.
float dots(vec2 p, float radius) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 c = vec2(hash21(i + 3.7), hash21(i + 9.1));
	return smoothstep(radius, radius * 0.2, length(f - c)) * step(0.35, hash21(i + 1.3));
}
