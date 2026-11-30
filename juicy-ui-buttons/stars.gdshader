shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never;
// The sky: a few hundred small stars that twinkle a little, and a faint purple and teal haze.

uniform float density = 0.30;

varying vec3 dir;

vec3 hash33(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash33(i).x, hash33(i + vec3(1, 0, 0)).x, f.x), mix(hash33(i + vec3(0, 1, 0)).x, hash33(i + vec3(1, 1, 0)).x, f.x), f.y),
			mix(mix(hash33(i + vec3(0, 0, 1)).x, hash33(i + vec3(1, 0, 1)).x, f.x), mix(hash33(i + vec3(0, 1, 1)).x, hash33(i + vec3(1, 1, 1)).x, f.x), f.y), f.z);
}

vec3 layer(vec3 d, float scale, float radius, float strength) {
	vec3 s = d * scale;
	vec3 id = floor(s);
	vec3 h = hash33(id);
	if (h.x > density) {
		return vec3(0.0);
	}
	vec3 centre = id + 0.2 + 0.6 * hash33(id + 7.7);
	float dist = length(s - centre);
	float star = smoothstep(radius, 0.0, dist);
	float twinkle = 0.75 + 0.25 * sin(TIME * (1.0 + 3.0 * h.y) + h.z * 40.0);
	vec3 colour = mix(vec3(0.7, 0.85, 1.0), vec3(1.0, 0.9, 0.7), h.z);
	return colour * star * twinkle * strength * (0.5 + 1.5 * h.y);
}

void vertex() {
	dir = normalize(VERTEX);
}

void fragment() {
	vec3 d = normalize(dir);
	vec3 col = layer(d, 70.0, 0.10, 1.6) + layer(d, 130.0, 0.14, 1.1) + layer(d, 40.0, 0.09, 2.2);
	float haze = vnoise(d * 3.0) * vnoise(d * 5.5 + 4.0);
	col += mix(vec3(0.20, 0.07, 0.35), vec3(0.04, 0.22, 0.30), vnoise(d * 2.0 + 9.0)) * haze * 0.55;
	ALBEDO = col;
}
