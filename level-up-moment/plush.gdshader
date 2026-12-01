shader_type spatial;
#include "res://plush_common.gdshaderinc"
// The plush in the garden's sun: a warm glow where the fabric catches the light and a rim from the sun behind it. The
// fabric glow is Tibo's. The overalls are painted here, from each vertex's place in the plush's rest pose (plush.gd
// stores it in the vertex colour), so they stay on the body while the arms move across it.

uniform int outfit = 0; // 0 bare, 1 red overalls
uniform vec3 rim_colour : source_color = vec3(1.0, 0.8, 0.5);
uniform float flash = 0.0;
uniform float debug = 0.0;

varying vec3 rest;

void vertex() {
	rest = vec3((COLOR.r - 0.5) * 2.0, COLOR.g * 1.4, COLOR.b - 0.5);
}

void fragment() {
	vec3 fabric = plush_colour(UV);
	// The arms are stretched when the gardener reaches, which shows the dark seam the texture hides inside the joint; the
	// arm (out past the shoulder in the rest pose) takes the plain fabric colour instead.
	vec3 plain = texture(albedo_texture, vec2(0.01, 0.01)).rgb;
	float arm = smoothstep(0.44, 0.47, abs(rest.x)) * (1.0 - smoothstep(0.1, 0.25, dot(fabric, vec3(0.333))));
	fabric = mix(fabric, plain, arm);
	vec3 body = fabric;
	if (outfit == 1) {
		// Dungarees over the lower body: a soft red twill with a darker pocket and two gold buttons.
		float lower = smoothstep(0.585, 0.565, rest.y) * smoothstep(0.2, 0.235, rest.y) * smoothstep(0.54, 0.5, abs(rest.x));
		vec2 q = rest.xy * 60.0;
		float twill = 0.5 + 0.5 * sin((q.x + q.y) * 1.4);
		vec3 cloth = vec3(0.86, 0.2, 0.17) * (0.94 + 0.08 * twill);
		float pocket = smoothstep(0.17, 0.155, abs(rest.x)) * smoothstep(0.33, 0.345, rest.y) * smoothstep(0.47, 0.455, rest.y);
		cloth = mix(cloth, vec3(0.62, 0.13, 0.12), pocket * 0.8);
		float seam = smoothstep(0.012, 0.004, abs(rest.y - 0.568));
		cloth = mix(cloth, vec3(1.0, 0.82, 0.42), seam * 0.8);
		for (int k = 0; k < 2; k++) {
			float bx = k == 0 ? -0.3 : 0.3;
			float button = smoothstep(0.036, 0.03, length(vec2(rest.x - bx, rest.y - 0.51)));
			cloth = mix(cloth, vec3(1.0, 0.76, 0.22), button);
		}
		body = mix(fabric, cloth, lower);
	}
	if (debug > 0.5) {
		body = vec3(fract(rest.x * 5.0), fract(rest.y * 5.0), fract(rest.z * 5.0));
	}
	ALBEDO = body;
	NORMAL_MAP = texture(normal_texture, UV).xyz;
	EMISSION = mix(vec3(1.0), ALBEDO, 0.75) * clamp(smoothstep(0.6, 0.7, fresnel(1.0, NORMAL, VIEW)) * NORMAL.y, 0.0, 1.0) * 0.5;
	EMISSION += rim_colour * smoothstep(0.7, 0.97, fresnel(2.0, NORMAL, VIEW)) * 0.7;
	EMISSION = mix(EMISSION, vec3(3.0), flash);
	ALBEDO = mix(ALBEDO, vec3(0.0), flash);
	ROUGHNESS = 0.8;
	SPECULAR = 0.4;
}
