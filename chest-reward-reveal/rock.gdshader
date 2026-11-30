shader_type spatial;
render_mode cull_disabled;
// Damp cave rock from world-space noise: two tones, mossy hollows, a bumpy surface and wet
// patches that shine. No textures, so a stalactite and the wall behind it are the same stone.

uniform vec4 stone_a : source_color = vec4(0.17, 0.17, 0.16, 1.0);
uniform vec4 stone_b : source_color = vec4(0.30, 0.27, 0.23, 1.0);
uniform vec4 moss : source_color = vec4(0.1, 0.21, 0.14, 1.0);
uniform float scale = 0.7;
uniform float bump = 0.55;
uniform float wetness = 0.55;

varying vec3 wpos;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x),
				mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
				mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 4; i++) {
		s += a * vnoise(p);
		p = p * 2.03 + vec3(7.1, 3.7, 1.3);
		a *= 0.5;
	}
	return s;
}

// Ridged noise gives the sharp strata of stone.
float height(vec3 p) {
	float r = 1.0 - abs(vnoise(p * 1.7) * 2.0 - 1.0);
	return fbm(p * 2.2) * 0.65 + r * r * 0.5;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 p = wpos * scale;
	float tone = fbm(p * 0.9);
	float patch = fbm(p * 0.35 + vec3(11.0));
	float h = height(p);
	float e = 0.06;
	vec3 grad = vec3(height(p + vec3(e, 0, 0)) - h, height(p + vec3(0, e, 0)) - h, height(p + vec3(0, 0, e)) - h) / e;
	vec3 view_grad = (VIEW_MATRIX * vec4(grad, 0.0)).xyz;
	NORMAL = normalize(NORMAL - view_grad * bump * 0.35);
	vec3 col = mix(stone_a.rgb, stone_b.rgb, smoothstep(0.3, 0.7, tone));
	float hollow = smoothstep(0.52, 0.3, h) * smoothstep(0.38, 0.62, patch);
	col = mix(col, moss.rgb, hollow * 0.8);
	col *= 0.7 + 0.5 * h;
	ALBEDO = col;
	float wet = smoothstep(0.55, 0.72, fbm(p * 0.6 + vec3(3.0))) * wetness;
	ROUGHNESS = mix(0.92, 0.28, wet);
	SPECULAR = mix(0.35, 0.75, wet);
}
