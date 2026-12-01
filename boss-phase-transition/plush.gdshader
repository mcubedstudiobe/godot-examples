shader_type spatial;
#include "res://plush_common.gdshaderinc"
// The plush in the forge's light: a warm glow where the fabric catches the lava and a rim from the fire behind it.
// The fabric glow is Tibo's. The outfits are painted here, from each vertex's place in the plush's rest pose
// (plush.gd stores it in the vertex colour), so they stay on the body while the arms move across it.
//
// The boss's rage lives in three uniforms: `anger` turns the fabric from its own colour to a hot red, `glow` makes
// it shine from within, and `flash` is the short bright tint when it roars.

uniform int outfit = 0; // 0 the boss's hide, 1 the knight's tabard
uniform vec3 body_colour : source_color = vec3(1.0);
uniform float recolour = 0.0;
uniform vec3 rim_colour : source_color = vec3(1.0, 0.45, 0.18);
uniform float anger = 0.0;
uniform vec3 anger_colour : source_color = vec3(1.0, 0.16, 0.06);
uniform float glow = 0.0;
uniform float flash = 0.0;
uniform vec3 flash_colour : source_color = vec3(1.0, 0.52, 0.22);
uniform float ward = 0.0;
uniform vec3 ward_colour : source_color = vec3(0.45, 0.78, 1.0);
uniform float debug = 0.0;

varying vec3 rest;

void vertex() {
	rest = vec3((COLOR.r - 0.5) * 2.0, COLOR.g * 1.4, COLOR.b - 0.5);
}

void fragment() {
	vec3 fabric = plush_colour(UV);
	// The eyes keep their own colours: the body colour and the rage only touch the fabric around them.
	vec2 q = (UV - EYE_CENTER) / EYE_HALF;
	float in_eye_box = 1.0 - step(1.0, max(abs(q.x), abs(q.y)));
	// Inside the eye's box only the face colour around the eye is blue: the eye itself (white, black, shine) is not.
	float blue = smoothstep(0.02, 0.1, fabric.b - max(fabric.r, fabric.g));
	float on_eye = in_eye_box * (1.0 - blue);
	float luma = dot(fabric, vec3(0.299, 0.587, 0.114));
	// The body colour repaints the fabric by its brightness, so the boss's hide is red-brown whatever the plush's blue.
	vec3 own = mix(fabric, vec3(luma) * 1.9 * body_colour, recolour);
	vec3 body = mix(own, vec3(luma) * 1.7 * anger_colour, anger * 0.78);
	body = mix(body, fabric, on_eye);
	// Angry brows: a dark slanted bar over each eye that grows in with the rage. The eye's box is drawn once, so the
	// slant runs the same way in both eyes' space and meets in a frown over the nose.
	float frown = clamp(anger * 1.6, 0.0, 1.0);
	float line_y = -0.45 + 0.75 * q.x;
	float brow = in_eye_box * frown * smoothstep(0.3, 0.2, abs(q.y - line_y)) * smoothstep(1.0, 0.86, abs(q.x));
	body = mix(body, vec3(0.05, 0.01, 0.01), brow);
	if (outfit == 0) {
		// The boss's loincloth: dark leather over the lower body with a stitched belt and a bronze buckle.
		float lower = smoothstep(0.62, 0.58, rest.y) * smoothstep(0.26, 0.3, rest.y) * smoothstep(0.55, 0.49, abs(rest.x));
		float belt = smoothstep(0.64, 0.62, rest.y) * smoothstep(0.55, 0.57, rest.y) * smoothstep(0.6, 0.5, abs(rest.x));
		vec3 leather = vec3(0.2, 0.12, 0.09) * (0.8 + 0.4 * fract(rest.x * 7.0 + rest.z * 3.0));
		body = mix(body, leather, lower);
		body = mix(body, vec3(0.34, 0.2, 0.1), belt);
		float buckle = belt * smoothstep(0.1, 0.05, abs(rest.x)) * step(0.0, rest.z);
		body = mix(body, vec3(0.95, 0.66, 0.2), buckle);
	} else {
		// The knight's tabard: blue over the chest with a cream stripe down the front.
		float chest = smoothstep(0.5, 0.54, rest.y) * smoothstep(0.9, 0.84, rest.y) * smoothstep(0.52, 0.46, abs(rest.x));
		float stripe = chest * smoothstep(0.1, 0.06, abs(rest.x));
		vec3 cloth = vec3(0.14, 0.3, 0.62) * (0.88 + 0.2 * fract(rest.y * 22.0));
		body = mix(body, cloth, chest);
		body = mix(body, vec3(0.96, 0.9, 0.74), stripe);
	}
	if (debug > 0.5) {
		body = vec3(fract(rest.x * 5.0), fract(rest.y * 5.0), fract(rest.z * 5.0));
	}
	ALBEDO = body;
	NORMAL_MAP = texture(normal_texture, UV).xyz;
	float rim = fresnel(2.0, NORMAL, VIEW);
	EMISSION = mix(vec3(1.0), ALBEDO, 0.75) * clamp(smoothstep(0.6, 0.7, fresnel(1.0, NORMAL, VIEW)) * NORMAL.y, 0.0, 1.0) * 0.5;
	EMISSION += rim_colour * smoothstep(0.7, 0.97, rim) * 0.7;
	// The rage glow: the whole fabric shines red from inside, strongest at the silhouette, and breathes.
	float beat = 0.88 + 0.12 * sin(TIME * 7.0);
	EMISSION += anger_colour * glow * beat * (0.25 + 0.75 * pow(fresnel(1.2, NORMAL, VIEW), 1.1)) * (0.4 + luma) * (1.0 - on_eye);
	// The roar's flash: a warm tint added over the picture, so the fabric and the face are still there under it.
	// It is strongest at the silhouette and weak on the flat of the face, and the eyes get none of it, so the eyes, the
	// brows and the mouth keep their contrast at the peak.
	EMISSION += flash_colour * flash * (0.3 + 0.7 * pow(fresnel(1.2, NORMAL, VIEW), 1.1)) * (1.0 - on_eye);
	// The ward shimmer while the boss cannot be hurt: a cool band along the silhouette that crawls upward.
	float crawl = 0.5 + 0.5 * sin(rest.y * 16.0 - TIME * 6.0);
	EMISSION += ward_colour * ward * (0.06 + 0.9 * smoothstep(0.55, 0.95, rim)) * (0.6 + 0.4 * crawl);
	ROUGHNESS = 0.8;
	SPECULAR = 0.4;
}
