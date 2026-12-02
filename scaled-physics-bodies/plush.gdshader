shader_type spatial;
#include "res://plush_common.gdshaderinc"
// The plush at the fair in the afternoon sun: the fabric glow is Tibo's, a soft fill keeps a face that turns from the sun readable, and a faint
// warm rim comes from behind. The outfits are painted here, from each vertex's place in the plush's rest pose (plush.gd stores it in the vertex
// colour), so they stay on the body while the arms move across it.
//   outfit 1  the farmer's denim dungarees with a patch pocket and brass buttons, and a red spotted neckerchief
//   outfit 2  the judge's navy blazer with cream piping, a white shirt, gold buttons and a red bow tie
//   dye       tints the fabric (the eyes keep their own colours), so one plush can be another colour

uniform int outfit = 0;
uniform vec3 rim_colour : source_color = vec3(0.75, 0.88, 1.0);
uniform vec3 dye : source_color = vec3(1.0, 1.0, 1.0);
uniform float dye_amount = 0.0;
uniform float flash = 0.0;
// How much of the fabric's own glow shows: the scene's light scales it, so the plush is dark when the scene is.
uniform float glow_scale = 1.0;
// How strong the rim is.
uniform float rim_strength = 0.5;
uniform float debug = 0.0;
// A soft fill from the camera's side, so the face and chest read against the dark: its colour and how much of it.
uniform vec3 fill_colour : source_color = vec3(1.0, 0.95, 0.88);
uniform float fill_amount = 0.18;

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
		// The farmer's dungarees: denim twill over the lower body with a patch pocket, orange stitching down the seams, two brass buttons, and a red
		// spotted neckerchief knotted at the throat.
		float lower = smoothstep(0.585, 0.565, rest.y) * smoothstep(0.2, 0.235, rest.y) * smoothstep(0.54, 0.5, abs(rest.x));
		vec2 q = rest.xy * 70.0;
		float twill = 0.5 + 0.5 * sin((q.x + q.y) * 1.5);
		vec3 cloth = vec3(0.17, 0.33, 0.62) * (0.92 + 0.1 * twill);
		float pocket = smoothstep(0.17, 0.155, abs(rest.x)) * smoothstep(0.33, 0.345, rest.y) * smoothstep(0.47, 0.455, rest.y);
		cloth = mix(cloth, vec3(0.12, 0.24, 0.48), pocket * 0.9);
		float seam = smoothstep(0.012, 0.004, abs(rest.y - 0.568)) + smoothstep(0.01, 0.003, abs(abs(rest.x) - 0.17)) * step(0.0, rest.z) * 0.8 * step(rest.y, 0.45);
		cloth = mix(cloth, vec3(0.98, 0.62, 0.2), clamp(seam, 0.0, 1.0) * 0.85);
		for (int k = 0; k < 2; k++) {
			float bx = k == 0 ? -0.3 : 0.3;
			float button = smoothstep(0.036, 0.03, length(vec2(rest.x - bx, rest.y - 0.51)));
			cloth = mix(cloth, vec3(0.95, 0.75, 0.25), button);
		}
		body = mix(body, cloth, lower);
		float scarf = smoothstep(0.62, 0.6, rest.y) * smoothstep(0.545, 0.565, rest.y) * smoothstep(0.46, 0.4, abs(rest.x));
		float dots_x = fract(rest.x * 26.0 + rest.z * 4.0);
		float dots_y = fract(rest.y * 26.0);
		float spot = smoothstep(0.26, 0.2, length(vec2(dots_x, dots_y) - 0.5));
		vec3 kerchief = mix(vec3(0.86, 0.12, 0.14), vec3(1.0, 0.96, 0.9), spot);
		body = mix(body, kerchief, scarf);
	} else if (outfit == 2) {
		// The judge's blazer: navy with cream piping, open at the front on a white shirt, gold buttons and a red bow tie at the collar.
		float lower = smoothstep(0.585, 0.565, rest.y) * smoothstep(0.17, 0.2, rest.y) * smoothstep(0.58, 0.54, abs(rest.x));
		vec2 w = rest.xy * 80.0;
		float weave = 0.5 + 0.5 * sin(w.x * 1.3) * sin(w.y * 1.1);
		vec3 cloth = vec3(0.09, 0.15, 0.34) * (0.9 + 0.14 * weave);
		float open_front = smoothstep(0.075, 0.06, abs(rest.x)) * step(0.0, rest.z);
		float edge = smoothstep(0.016, 0.008, abs(abs(rest.x) - 0.078)) * step(0.0, rest.z);
		float hem = smoothstep(0.012, 0.004, abs(rest.y - 0.2));
		cloth = mix(cloth, vec3(1.0, 0.95, 0.8), max(edge, hem));
		cloth = mix(cloth, vec3(0.97, 0.97, 0.95), open_front * (1.0 - edge));
		for (int k = 0; k < 3; k++) {
			float by = 0.5 - 0.1 * float(k);
			float button = smoothstep(0.03, 0.022, length(vec2(rest.x - 0.115, rest.y - by))) * step(0.0, rest.z);
			cloth = mix(cloth, vec3(1.0, 0.8, 0.3), button);
		}
		body = mix(body, cloth, lower);
		float tie_l = smoothstep(0.05, 0.034, length(vec2((abs(rest.x) - 0.08) * 0.7, rest.y - 0.585))) * step(0.0, rest.z);
		float tie_k = smoothstep(0.026, 0.017, length(vec2(rest.x, rest.y - 0.585))) * step(0.0, rest.z);
		body = mix(body, vec3(0.86, 0.1, 0.12), max(tie_l, tie_k));
	}
	if (debug > 0.5) {
		body = vec3(fract(rest.x * 5.0), fract(rest.y * 5.0), fract(rest.z * 5.0));
	}
	ALBEDO = body;
	NORMAL_MAP = texture(normal_texture, UV).xyz;
	EMISSION = mix(vec3(1.0), ALBEDO, 0.75) * clamp(smoothstep(0.6, 0.7, fresnel(1.0, NORMAL, VIEW)) * NORMAL.y, 0.0, 1.0) * 0.5;
	EMISSION *= glow_scale;
	EMISSION += rim_colour * smoothstep(0.7, 0.97, fresnel(2.0, NORMAL, VIEW)) * rim_strength;
	float to_camera = max(dot(NORMAL, vec3(0.0, 0.0, 1.0)), 0.0);
	EMISSION += fill_colour * (0.25 + ALBEDO) * to_camera * fill_amount;
	EMISSION = mix(EMISSION, vec3(3.0), flash);
	ALBEDO = mix(ALBEDO, vec3(0.0), flash);
	ROUGHNESS = 0.8;
	SPECULAR = 0.4;
}
