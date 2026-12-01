shader_type spatial;
#include "res://plush_common.gdshaderinc"
#include "res://noise.gdshaderinc"
// The plush under the tent's spotlights: a warm rim where the fabric catches the light behind it. The fabric glow is Tibo's.
// The coat is painted here, from each vertex's place in the plush's rest pose (plush.gd stores it in the vertex colour), so
// it stays on the body while the arms move across it.
//   outfit 1  the ringmaster's coat: red cloth, a gold collar and hem, and two rows of gold buttons

uniform int outfit = 1;
uniform vec3 rim_colour : source_color = vec3(1.0, 0.8, 0.55);
uniform vec3 cloth : source_color = vec3(0.72, 0.08, 0.1);
uniform vec3 cloth_light : source_color = vec3(0.9, 0.2, 0.18);
uniform vec3 trim : source_color = vec3(1.0, 0.8, 0.3);
uniform float flash = 0.0;
uniform float debug = 0.0;

varying vec3 rest;

void vertex() {
	rest = vec3((COLOR.r - 0.5) * 2.0, COLOR.g * 1.4, COLOR.b - 0.5);
}

void fragment() {
	vec3 fabric = plush_colour(UV);
	// The arms are stretched when a plush reaches, which shows the dark seam the texture hides inside the joint; the
	// arm (out past the shoulder in the rest pose) takes the plain fabric colour instead.
	vec3 plain = texture(albedo_texture, vec2(0.01, 0.01)).rgb;
	float arm = smoothstep(0.44, 0.47, abs(rest.x)) * (1.0 - smoothstep(0.1, 0.25, dot(fabric, vec3(0.333))));
	fabric = mix(fabric, plain, arm);
	vec3 body = fabric;
	float rough = 0.8;
	if (outfit == 1) {
		// A coat: the body from the hem to the collar, a little cloth weave in it.
		float lower = smoothstep(0.625, 0.6, rest.y) * smoothstep(0.1, 0.14, rest.y) * smoothstep(0.62, 0.56, abs(rest.x));
		vec2 q = rest.xy * 46.0;
		float weave = 0.5 + 0.5 * sin(q.y * 1.7 + sin(q.x * 0.9) * 1.3);
		vec3 coat = mix(cloth, cloth_light, weave * 0.3);
		// Gold trim: a band at the hem and a thinner line at the collar.
		float hem = smoothstep(0.03, 0.012, abs(rest.y - 0.165));
		float collar = smoothstep(0.016, 0.006, abs(rest.y - 0.595));
		// Two columns of gold buttons down the front.
		vec2 b = vec2(abs(rest.x) - 0.075, rest.y - 0.2);
		float row = floor(b.y / 0.09 + 0.5);
		float button = smoothstep(0.026, 0.018, length(vec2(b.x, b.y - row * 0.09)))
				* step(0.0, rest.z) * step(0.0, row) * step(row, 3.0);
		// A white shirt front between the buttons.
		float front = smoothstep(0.07, 0.05, abs(rest.x)) * step(0.0, rest.z) * smoothstep(0.55, 0.5, rest.y);
		coat = mix(coat, vec3(0.96, 0.92, 0.84), front * 0.8);
		coat = mix(coat, trim, max(hem, collar) * 0.95);
		coat = mix(coat, trim, button);
		body = mix(fabric, coat, lower);
		rough = mix(0.8, 0.7, lower);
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
	ROUGHNESS = rough;
	SPECULAR = 0.4;
}
