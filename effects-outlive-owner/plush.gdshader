shader_type spatial;
#include "res://plush_common.gdshaderinc"
// The plush on the rooftop at night: the fabric glow is Tibo's, a soft cool fill keeps a face that turns from the lamps readable, and a faint
// rim comes from the city. The outfits are painted here, from each vertex's place in the plush's rest pose (plush.gd stores it in the vertex
// colour), so they stay on the body while the arms move across it.
//   outfit 1  the celebrant's party waistcoat: a plum body with a gold edge, three brass buttons and a gold bow tie at the collar
//   outfit 2  the watcher's scarf: a thick red-and-cream striped knitted scarf wound round the neck with a hanging end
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
uniform float debug = 0.0;
// A soft fill from the camera's side, so the face and chest read against the dark: its colour and how much of it.
uniform vec3 fill_colour : source_color = vec3(0.55, 0.62, 1.0);
uniform float fill_amount = 0.22;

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
		// A waistcoat: the body from the shoulders to the hem, open down the middle front with a gold edge.
		float lower = smoothstep(0.585, 0.565, rest.y) * smoothstep(0.17, 0.2, rest.y) * smoothstep(0.58, 0.54, abs(rest.x));
		vec2 w = rest.xy * 70.0;
		float weave = 0.5 + 0.5 * sin(w.x * 1.3) * sin(w.y * 1.1);
		vec3 cloth = vec3(0.4, 0.12, 0.42) * (0.9 + 0.14 * weave);
		float edge = smoothstep(0.016, 0.008, abs(abs(rest.x) - 0.05)) * step(0.0, rest.z);
		float hem = smoothstep(0.012, 0.004, abs(rest.y - 0.2));
		cloth = mix(cloth, vec3(1.0, 0.76, 0.26), max(edge, hem));
		for (int k = 0; k < 3; k++) {
			float by = 0.5 - 0.1 * float(k);
			float button = smoothstep(0.03, 0.022, length(vec2(rest.x - 0.115, rest.y - by))) * step(0.0, rest.z);
			cloth = mix(cloth, vec3(1.0, 0.82, 0.38), button);
		}
		body = mix(body, cloth, lower);
		float tie_l = smoothstep(0.045, 0.03, length(vec2((abs(rest.x) - 0.075) * 0.7, rest.y - 0.585))) * step(0.0, rest.z);
		float tie_k = smoothstep(0.025, 0.016, length(vec2(rest.x, rest.y - 0.585))) * step(0.0, rest.z);
		body = mix(body, vec3(1.0, 0.8, 0.28), max(tie_l, tie_k));
	} else if (outfit == 2) {
		float band = smoothstep(0.62, 0.56, rest.y) * smoothstep(0.5, 0.545, rest.y);
		float ring = smoothstep(0.62, 0.575, rest.y) * smoothstep(0.52, 0.55, rest.y) * smoothstep(0.5, 0.42, abs(rest.x));
		float stripe = smoothstep(0.42, 0.5, fract((rest.x + rest.z) * 14.0));
		vec2 w = rest.xy * 90.0;
		float knit = 0.5 + 0.5 * sin(w.x * 1.7) * sin(w.y * 1.3);
		vec3 wool = mix(vec3(0.82, 0.14, 0.18), vec3(0.96, 0.9, 0.78), stripe) * (0.86 + 0.18 * knit);
		float tail = smoothstep(0.5, 0.46, rest.y) * smoothstep(0.22, 0.28, rest.y) * smoothstep(0.1, 0.07, abs(rest.x - 0.16)) * step(0.0, rest.z);
		float tail_stripe = smoothstep(0.45, 0.55, fract(rest.y * 14.0));
		vec3 tail_col = mix(vec3(0.82, 0.14, 0.18), vec3(0.96, 0.9, 0.78), tail_stripe) * (0.86 + 0.18 * knit);
		body = mix(body, wool, max(ring, band));
		body = mix(body, tail_col, tail);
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
