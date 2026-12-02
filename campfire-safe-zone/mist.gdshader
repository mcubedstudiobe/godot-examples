shader_type fog;
// Drifting mist for the forest: a fog shader gives each cell of the volumetric fog its own density, here a slowly sliding blob of
// noise that hugs the ground. Its density is zero in the plain version; the lesson raises it with the clear-air layer.

uniform float density = 0.0;
uniform vec3 albedo : source_color = vec3(0.55, 0.66, 0.95);
uniform vec3 wind = vec3(0.11, 0.0, 0.045);
uniform float scale = 0.2;

float hash13(vec3 p) {
	uvec3 q = uvec3(ivec3(floor(p) + 1024.0)) * uvec3(1597334673u, 3812015801u, 2798796415u);
	uint n = (q.x ^ q.y ^ q.z) * 1597334673u;
	n ^= n >> 15u;
	n *= 2246822519u;
	n ^= n >> 13u;
	return float(n) * (1.0 / 4294967296.0);
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash13(i), hash13(i + vec3(1, 0, 0)), f.x), mix(hash13(i + vec3(0, 1, 0)), hash13(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(hash13(i + vec3(0, 0, 1)), hash13(i + vec3(1, 0, 1)), f.x), mix(hash13(i + vec3(0, 1, 1)), hash13(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}

void fog() {
	vec3 p = WORLD_POSITION * scale + wind * TIME;
	float n = vnoise(p) * 0.6 + vnoise(p * 2.3 + 7.1) * 0.3 + vnoise(p * 4.7 + 3.3) * 0.1;
	float low = smoothstep(3.4, 0.2, WORLD_POSITION.y);
	DENSITY = density * smoothstep(0.28, 0.82, n) * (0.3 + 0.7 * low);
	ALBEDO = albedo;
}
