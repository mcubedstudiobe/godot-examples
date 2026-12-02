shader_type spatial;
render_mode diffuse_burley;
#include "res://noise.gdshaderinc"
// A log: ridged brown bark along its length and pale wood with growth rings on its cut ends. A log is a cylinder, so its length runs along the mesh's own
// Y axis; the shader reads that, so the bark stays on the log as it swings.

uniform vec3 bark : source_color = vec3(0.4, 0.26, 0.17);
uniform vec3 bark_light : source_color = vec3(0.62, 0.43, 0.27);
uniform vec3 wood_a : source_color = vec3(0.92, 0.72, 0.46);
uniform vec3 wood_b : source_color = vec3(0.74, 0.52, 0.3);

varying vec3 local;
varying vec3 local_normal;

void vertex() {
	local = VERTEX;
	local_normal = NORMAL;
}

void fragment() {
	vec3 col;
	if (abs(local_normal.y) > 0.9) {
		float r = length(local.xz);
		float wobble = vnoise(local.xz * 9.0) * 0.03;
		col = mix(wood_a, wood_b, step(0.5, fract((r + wobble) * 10.0)));
	} else {
		float a = atan(local.z, local.x);
		float ridge = 0.5 + 0.5 * sin(a * 11.0 + vnoise(vec2(a * 3.0, local.y * 2.0)) * 3.0);
		float streak = vnoise(vec2(a * 6.0, local.y * 5.0));
		col = mix(bark, bark_light, clamp(0.25 * ridge + 0.5 * streak, 0.0, 1.0));
	}
	ALBEDO = col;
	ROUGHNESS = 0.9;
	SPECULAR = 0.12;
	RIM = 0.2;
	RIM_TINT = 0.5;
}
