shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
// A far ridge of snowy mountains, drawn as a silhouette with dawn light on its tops. Three of
// these at different distances give the lake its backdrop; each fades into the haze at its foot.

uniform vec4 foot : source_color = vec4(0.62, 0.62, 0.86, 1.0);
uniform vec4 body : source_color = vec4(0.45, 0.48, 0.78, 1.0);
uniform vec4 lit : source_color = vec4(1.0, 0.75, 0.74, 1.0);
uniform float peak_height = 0.7;
uniform float roughness_scale = 5.0;
uniform float seed = 0.0;

float hash(float n) {
	return fract(sin(n * 91.3458) * 47453.5453);
}

float noise(float x) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash(i), hash(i + 1.0), f);
}

float skyline(float x) {
	float v = 0.0;
	float a = 0.55;
	float p = x;
	for (int i = 0; i < 4; i++) {
		v += a * (1.0 - abs(2.0 * noise(p) - 1.0));
		p = p * 2.17 + 3.7;
		a *= 0.45;
	}
	return v;
}

void fragment() {
	float x = UV.x * roughness_scale + seed;
	float height = skyline(x) * peak_height;
	float y = 1.0 - UV.y;
	if (y > height) {
		discard;
	}
	float t = y / max(height, 0.001);
	vec3 colour = mix(foot.rgb, body.rgb, smoothstep(0.0, 0.7, t));
	// The sun is low on the left: slopes that face it are pink, the rest are cool.
	float slope = skyline(x + 0.03) - skyline(x - 0.03);
	colour = mix(colour, lit.rgb, smoothstep(0.55, 1.0, t) * clamp(0.55 - slope * 4.0, 0.0, 1.0));
	ALBEDO = colour;
	ALPHA = smoothstep(0.0, 0.1, y);
}
