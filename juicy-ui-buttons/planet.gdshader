shader_type spatial;
render_mode cull_back;
// A made-up planet: oceans, lilac and green continents, polar ice, drifting clouds and a glowing
// atmosphere. Everything comes from the sphere's own position, so turning the mesh turns the
// planet, and the clouds drift a little faster than the ground.

uniform float cloud_speed = 0.012;

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash13(i), hash13(i + vec3(1, 0, 0)), f.x), mix(hash13(i + vec3(0, 1, 0)), hash13(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(hash13(i + vec3(0, 0, 1)), hash13(i + vec3(1, 0, 1)), f.x), mix(hash13(i + vec3(0, 1, 1)), hash13(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}

float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 6; i++) {
		v += a * vnoise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

varying vec3 local_pos;

void vertex() {
	local_pos = normalize(VERTEX);
}

void fragment() {
	vec3 p = local_pos;
	float land = fbm(p * 2.4 + 3.1);
	float shore = smoothstep(0.50, 0.53, land);
	vec3 deep = vec3(0.16, 0.07, 0.36);
	vec3 shallow = vec3(0.42, 0.22, 0.62);
	vec3 ocean = mix(deep, shallow, smoothstep(0.30, 0.52, land));
	float hills = fbm(p * 7.0);
	vec3 ground = mix(vec3(0.95, 0.52, 0.40), vec3(0.98, 0.72, 0.52), smoothstep(0.35, 0.75, hills));
	ground = mix(ground, vec3(0.99, 0.84, 0.62), smoothstep(0.56, 0.70, land));
	vec3 col = mix(ocean, ground, shore);
	float ice = smoothstep(0.80, 0.92, abs(p.y) + (fbm(p * 5.0) - 0.5) * 0.18);
	col = mix(col, vec3(0.93, 0.97, 1.0), ice);
	vec3 cp = p * 3.2 + vec3(TIME * cloud_speed, 0.0, TIME * cloud_speed * 0.6);
	float cloud = smoothstep(0.52, 0.78, fbm(cp));
	col = mix(col, vec3(1.0), cloud * 0.85);
	ALBEDO = col;
	ROUGHNESS = mix(0.35, 0.9, shore);
	SPECULAR = 0.5;
	// The atmosphere: a blue rim, strongest where the sun lights the planet.
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = vec3(1.0, 0.55, 0.85) * rim * 1.1 + col * 0.03;
}
