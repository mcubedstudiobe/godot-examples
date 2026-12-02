shader_type sky;
// Dusk over a stadium: a deep blue overhead, a violet band, and a last warm glow low on the horizon behind the stand, with a few early stars.

uniform vec3 zenith : source_color = vec3(0.04, 0.06, 0.2);
uniform vec3 mid : source_color = vec3(0.3, 0.16, 0.42);
uniform vec3 glow : source_color = vec3(0.98, 0.52, 0.36);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = clamp(d.y, -0.2, 1.0);
	vec3 c = mix(glow, mid, smoothstep(0.0, 0.14, h));
	c = mix(c, zenith, smoothstep(0.1, 0.55, h));
	vec2 cell = floor(vec2(atan(d.x, d.z), d.y) * 140.0);
	float star = step(0.9965, hash(cell)) * smoothstep(0.25, 0.5, h);
	c += vec3(0.9, 0.95, 1.0) * star * 0.9;
	COLOR = c;
}
