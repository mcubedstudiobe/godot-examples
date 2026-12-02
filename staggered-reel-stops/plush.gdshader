shader_type spatial;
#include "res://plush_common.gdshaderinc"
// The plush in the range's sun: a warm glow where the fabric catches the light and a rim from the sky behind it. The fabric
// glow is Tibo's. The camp outfits are painted here, from each vertex's place in the plush's rest pose (plush.gd stores it
// in the vertex colour), so they stay on the body while the arms move across it.
//   outfit 1  the archer's camp shirt: a green tunic with a darker hem, a leather belt with a brass buckle and a yellow
//             neckerchief knotted at the collar
//   outfit 3  pyjamas: a blue-and-white striped top with a little yellow moon on the chest
//   dye       tints the fabric (the eyes keep their own colours), so one plush can be another colour

uniform int outfit = 0;
uniform vec3 rim_colour : source_color = vec3(0.75, 0.88, 1.0);
uniform vec3 dye : source_color = vec3(1.0, 1.0, 1.0);
uniform float dye_amount = 0.0;
uniform float flash = 0.0;
// How much of the fabric's own glow shows: the storage room's light scales it, so the plush is dark when the room is.
uniform float glow_scale = 1.0;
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
		float lower = smoothstep(0.585, 0.565, rest.y) * smoothstep(0.17, 0.2, rest.y) * smoothstep(0.58, 0.54, abs(rest.x));
		vec2 w = rest.xy * 70.0;
		float weave = 0.5 + 0.5 * sin(w.x * 1.3) * sin(w.y * 1.1);
		vec3 cloth = vec3(0.16, 0.52, 0.27) * (0.9 + 0.14 * weave);
		cloth = mix(cloth, vec3(0.1, 0.34, 0.18), smoothstep(0.012, 0.004, abs(rest.y - 0.218)));
		float belt = smoothstep(0.03, 0.018, abs(rest.y - 0.36));
		cloth = mix(cloth, vec3(0.36, 0.2, 0.09), belt);
		float buckle = smoothstep(0.04, 0.032, length(vec2(rest.x, rest.y - 0.36))) * step(0.0, rest.z);
		cloth = mix(cloth, vec3(1.0, 0.78, 0.3), buckle);
		float scarf = smoothstep(0.03, 0.018, abs(rest.y - 0.574)) * smoothstep(0.56, 0.5, abs(rest.x));
		float knot = smoothstep(0.05, 0.04, length(vec2(rest.x - 0.04, rest.y - 0.545))) * step(0.0, rest.z);
		vec3 yellow = vec3(1.0, 0.82, 0.2);
		body = mix(body, cloth, lower);
		body = mix(body, yellow, max(scarf, knot));
	} else if (outfit == 2) {
		float lower = smoothstep(0.585, 0.565, rest.y) * smoothstep(0.2, 0.235, rest.y) * smoothstep(0.54, 0.5, abs(rest.x));
		vec2 w = rest.xy * 60.0;
		float twill = 0.5 + 0.5 * sin((w.x + w.y) * 1.4);
		vec3 cloth = vec3(0.96, 0.52, 0.16) * (0.94 + 0.08 * twill);
		float seam = smoothstep(0.012, 0.004, abs(rest.y - 0.568));
		cloth = mix(cloth, vec3(1.0, 0.86, 0.45), seam * 0.8);
		for (int k = 0; k < 2; k++) {
			float bx = k == 0 ? -0.3 : 0.3;
			float button = smoothstep(0.036, 0.03, length(vec2(rest.x - bx, rest.y - 0.51)));
			cloth = mix(cloth, vec3(1.0, 0.95, 0.8), button);
		}
		body = mix(body, cloth, lower);
	}
	if (outfit == 5) {
		// A mint knitted jumper with a cream stripe at the hem and a raspberry scarf knotted at the collar.
		float lower = smoothstep(0.585, 0.565, rest.y) * smoothstep(0.17, 0.2, rest.y) * smoothstep(0.58, 0.54, abs(rest.x));
		vec2 w = rest.xy * 90.0;
		float knit = 0.5 + 0.5 * sin(w.x * 1.6) * sin(w.y * 1.2);
		vec3 cloth = vec3(0.36, 0.82, 0.68) * (0.9 + 0.14 * knit);
		cloth = mix(cloth, vec3(1.0, 0.95, 0.84), smoothstep(0.012, 0.004, abs(rest.y - 0.25)));
		cloth = mix(cloth, vec3(1.0, 0.95, 0.84), smoothstep(0.012, 0.004, abs(rest.y - 0.215)));
		float scarf = smoothstep(0.034, 0.02, abs(rest.y - 0.574)) * smoothstep(0.56, 0.5, abs(rest.x));
		float knot = smoothstep(0.05, 0.04, length(vec2(rest.x - 0.05, rest.y - 0.54))) * step(0.0, rest.z);
		body = mix(body, cloth, lower);
		body = mix(body, vec3(0.93, 0.25, 0.46), max(scarf, knot));
	}
	if (outfit == 4) {
		// A yellow rain slicker: a glossy coat with a darker hem, a toggle row down the front and a deeper collar.
		float lower = smoothstep(0.585, 0.565, rest.y) * smoothstep(0.17, 0.2, rest.y) * smoothstep(0.58, 0.54, abs(rest.x));
		vec2 w = rest.xy * 50.0;
		float sheen = 0.5 + 0.5 * sin((w.x - w.y) * 0.8);
		vec3 cloth = vec3(1.0, 0.8, 0.14) * (0.93 + 0.1 * sheen);
		cloth = mix(cloth, vec3(0.86, 0.6, 0.06), smoothstep(0.012, 0.004, abs(rest.y - 0.215)));
		cloth = mix(cloth, vec3(0.86, 0.6, 0.06), smoothstep(0.575, 0.552, rest.y) * 0.9);
		for (int k = 0; k < 3; k++) {
			float by = 0.28 + 0.1 * float(k);
			float toggle = smoothstep(0.03, 0.022, length(vec2(rest.x - 0.02, rest.y - by))) * step(0.0, rest.z);
			cloth = mix(cloth, vec3(0.42, 0.24, 0.1), toggle);
		}
		float seam = smoothstep(0.008, 0.002, abs(rest.x - 0.02)) * step(0.0, rest.z) * smoothstep(0.17, 0.2, rest.y) * smoothstep(0.58, 0.55, rest.y);
		cloth = mix(cloth, vec3(0.8, 0.54, 0.04), seam * 0.8);
		body = mix(body, cloth, lower);
	}
	if (outfit == 3) {
		float lower = smoothstep(0.585, 0.565, rest.y) * smoothstep(0.17, 0.2, rest.y) * smoothstep(0.58, 0.54, abs(rest.x));
		float band = smoothstep(0.45, 0.55, fract(rest.y * 15.0));
		vec2 w = rest.xy * 80.0;
		float weave = 0.5 + 0.5 * sin(w.x * 1.3) * sin(w.y * 1.1);
		vec3 pale = vec3(0.86, 0.9, 1.0);
		vec3 navy = vec3(0.2, 0.3, 0.64);
		vec3 cloth = mix(pale, navy, band) * (0.93 + 0.1 * weave);
		float moon = smoothstep(0.05, 0.042, length(vec2(rest.x - 0.17, rest.y - 0.44)));
		float bite = smoothstep(0.045, 0.037, length(vec2(rest.x - 0.2, rest.y - 0.455)));
		cloth = mix(cloth, vec3(1.0, 0.84, 0.3), clamp(moon - bite, 0.0, 1.0) * step(0.0, rest.z));
		body = mix(body, cloth, lower);
	}
	if (debug > 0.5) {
		body = vec3(fract(rest.x * 5.0), fract(rest.y * 5.0), fract(rest.z * 5.0));
	}
	ALBEDO = body;
	NORMAL_MAP = texture(normal_texture, UV).xyz;
	EMISSION = mix(vec3(1.0), ALBEDO, 0.75) * clamp(smoothstep(0.6, 0.7, fresnel(1.0, NORMAL, VIEW)) * NORMAL.y, 0.0, 1.0) * 0.5;
	EMISSION += rim_colour * smoothstep(0.7, 0.97, fresnel(2.0, NORMAL, VIEW)) * 0.5;
	EMISSION *= glow_scale;
	EMISSION = mix(EMISSION, vec3(3.0), flash);
	ALBEDO = mix(ALBEDO, vec3(0.0), flash);
	ROUGHNESS = 0.8;
	SPECULAR = 0.4;
}
