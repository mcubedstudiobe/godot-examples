// Small value-noise helpers shared by the ground, path, grass and mushroom shaders.

// An integer hash of the cell, so the noise stays smooth and uncorrelated far from the origin (a fract-of-product
// hash loses its low bits a hundred metres out and shows as square tone blocks on the ground).
float hash21(vec2 p) {
	uvec2 v = uvec2(ivec2(floor(p * 16.0))) * 1664525u + 1013904223u;
	v.x += v.y * 1664525u;
	v.y += v.x * 1664525u;
	v ^= v >> 16u;
	v.x += v.y * 1664525u;
	v.y += v.x * 1664525u;
	v ^= v >> 16u;
	return float(v.x >> 8u) * (1.0 / 16777216.0);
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
