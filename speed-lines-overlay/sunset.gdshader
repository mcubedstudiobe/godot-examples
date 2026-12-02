shader_type sky;
// A low sun on the horizon: a peach glow that fades through rose and violet into a deep blue, a soft sun disc.
uniform vec3 sun_dir = vec3(0.5, 0.07, 0.86);
uniform vec3 zenith : source_color = vec3(0.16, 0.18, 0.46);
uniform vec3 mid : source_color = vec3(0.78, 0.38, 0.55);
uniform vec3 glow : source_color = vec3(1.0, 0.7, 0.42);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = clamp(d.y, -0.2, 1.0);
	vec3 c = mix(glow, mid, smoothstep(0.0, 0.18, h));
	c = mix(c, zenith, smoothstep(0.12, 0.7, h));
	float s = max(dot(d, normalize(sun_dir)), 0.0);
	c += vec3(1.0, 0.55, 0.3) * pow(s, 6.0) * 0.55;
	c += vec3(1.0, 0.9, 0.7) * smoothstep(0.9985, 0.9995, s) * 2.2;
	COLOR = c;
}
