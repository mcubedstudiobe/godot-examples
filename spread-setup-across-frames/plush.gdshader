shader_type spatial;
#include "res://plush_common.gdshaderinc"
// The Godot plush: the fabric glow is Tibo's, a faint rim comes from the dusk. The outfits are painted here, from each vertex's place in the plush's rest pose
// (plush.gd stores it in the vertex colour), so they stay on the body while the arms move across it.
//   outfit 2  a rider's jacket: an orange top with a pale seam and two buttons
//   outfit 3  a team shirt: vertical stripes in `jersey_a` and `jersey_b`, a pale collar and a hem
//   dye       tints the fabric (the eyes keep their own colours), so one plush can be another colour

uniform int outfit = 0;
uniform vec3 rim_colour : source_color = vec3(0.75, 0.88, 1.0);
uniform vec3 dye : source_color = vec3(1.0, 1.0, 1.0);
uniform float dye_amount = 0.0;
uniform float flash = 0.0;
// How much of the fabric's own glow shows: the storage room's light scales it, so the plush is dark when the room is.
uniform float glow_scale = 1.0;
// How strong the rim is.
uniform float rim_strength = 0.5;
uniform vec3 jersey_a : source_color = vec3(0.9, 0.2, 0.25);
uniform vec3 jersey_b : source_color = vec3(1.0, 0.96, 0.9);
uniform float debug = 0.0;

varying vec3 rest;

void vertex() {
	rest = vec3((COLOR.r - 0.5) * 2.0, COLOR.g * 1.4, COLOR.b - 0.5);
}

void fragment() {
	vec3 fabric = plush_colour(UV);
	// The arms are stretched when a plush reaches, which shows the dark seam the texture hides inside the joint; the arm
	// (out past the shoulder in the rest pose) takes the plain fabric colour instead.
	vec3 plain = texture(albedo_texture, vec2(0.01, 0.01)).rgb;
	float arm = smoothstep(0.44, 0.47, abs(rest.x)) * (1.0 - smoothstep(0.1, 0.25, dot(fabric, vec3(0.333))));
	fabric = mix(fabric, plain, arm);
	// A dye keeps the fabric's own light and dark, and leaves the eyes alone.
	vec2 q = (UV - EYE_CENTER) / EYE_HALF;
	float on_eye = step(abs(q.x), 1.0) * step(abs(q.y), 1.0);
	float lum = dot(fabric, vec3(0.299, 0.587, 0.114));
	vec3 dyed = dye * (0.35 + 0.9 * lum);
	vec3 body = mix(fabric, dyed, dye_amount * (1.0 - on_eye));
	if (outfit == 1) {
		// The skater's tee: coral, with a cream band across the chest and a yellow star badge, cut off at the shoulders and the hem like the plush's own shirt.
		float lower = smoothstep(0.585, 0.565, rest.y) * smoothstep(0.17, 0.2, rest.y) * smoothstep(0.58, 0.54, abs(rest.x));
		vec2 w = rest.xy * 70.0;
		float weave = 0.5 + 0.5 * sin(w.x * 1.3) * sin(w.y * 1.1);
		vec3 cloth = vec3(1.0, 0.42, 0.32) * (0.92 + 0.14 * weave);
		float band = smoothstep(0.035, 0.02, abs(rest.y - 0.43));
		cloth = mix(cloth, vec3(1.0, 0.95, 0.85), band);
		float hem = smoothstep(0.012, 0.004, abs(rest.y - 0.205));
		cloth = mix(cloth, vec3(0.96, 0.9, 0.78), hem);
		vec2 q2 = vec2(rest.x - 0.0, rest.y - 0.32);
		float star = smoothstep(0.05, 0.04, length(q2) * (1.0 + 0.35 * cos(5.0 * atan(q2.y, q2.x)))) * step(0.0, rest.z);
		cloth = mix(cloth, vec3(1.0, 0.84, 0.2), star);
		body = mix(body, cloth, lower);
	}
	if (outfit == 3) {
		float lower = smoothstep(0.585, 0.565, rest.y) * smoothstep(0.17, 0.2, rest.y) * smoothstep(0.58, 0.54, abs(rest.x));
		float stripe = step(0.5, fract(rest.x * 4.2 + 0.5));
		vec2 w = rest.xy * 80.0;
		float weave = 0.5 + 0.5 * sin(w.x * 1.3) * sin(w.y * 1.1);
		vec3 cloth = mix(jersey_a, jersey_b, stripe) * (0.92 + 0.14 * weave);
		float hem = smoothstep(0.02, 0.008, abs(rest.y - 0.205));
		cloth = mix(cloth, jersey_b, hem);
		body = mix(body, cloth, lower);
	}
	if (debug > 0.5) {
		body = vec3(fract(rest.x * 5.0), fract(rest.y * 5.0), fract(rest.z * 5.0));
	}
	ALBEDO = body;
	NORMAL_MAP = texture(normal_texture, UV).xyz;
	EMISSION = mix(vec3(1.0), ALBEDO, 0.75) * clamp(smoothstep(0.6, 0.7, fresnel(1.0, NORMAL, VIEW)) * NORMAL.y, 0.0, 1.0) * 0.5;
	EMISSION *= glow_scale;
	EMISSION += rim_colour * smoothstep(0.7, 0.97, fresnel(2.0, NORMAL, VIEW)) * rim_strength;
	EMISSION = mix(EMISSION, vec3(3.0), flash);
	ALBEDO = mix(ALBEDO, vec3(0.0), flash);
	ROUGHNESS = 0.8;
	SPECULAR = 0.4;
}
