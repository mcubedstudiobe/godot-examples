shader_type spatial;
#include "res://plush_common.gdshaderinc"
#include "res://noise.gdshaderinc"
// The plush under a dusk sky: a violet rim where the fabric catches the sky behind it. The fabric glow is Tibo's. The
// outfits are painted here, from each vertex's place in the plush's rest pose (plush.gd stores it in the vertex colour),
// so they stay on the body while the arms move across it.
//   outfit 1  the wizard's robe: deep violet cloth, a gold hem and collar, a belt and a few stars
//   outfit 2  the trainees' padded armour: a quilted jerkin with stitched diamonds and a leather belt

uniform int outfit = 0;
uniform vec3 rim_colour : source_color = vec3(0.7, 0.55, 1.0);
uniform vec3 cloth : source_color = vec3(0.3, 0.14, 0.55);
uniform vec3 cloth_light : source_color = vec3(0.42, 0.24, 0.72);
uniform vec3 trim : source_color = vec3(1.0, 0.8, 0.3);
uniform float flash = 0.0;
// How much of the unlit fabric glow and of the rim reaches the eye: the moor dims these on the trainees when the scene darkens.
uniform float fabric_glow = 1.0;
uniform float rim_scale = 1.0;
uniform float glow = 0.0;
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
		// A long robe: the belly down to the hem and the collar at the top.
		float lower = smoothstep(0.625, 0.6, rest.y) * smoothstep(0.1, 0.14, rest.y) * smoothstep(0.62, 0.56, abs(rest.x));
		float m = lower;
		vec2 q = rest.xy * 46.0;
		float weave = 0.5 + 0.5 * sin(q.y * 1.7 + sin(q.x * 0.9) * 1.3);
		vec3 robe = mix(cloth, cloth_light, weave * 0.35);
		// Gold trim: a band at the hem and a thinner line at the collar.
		float hem = smoothstep(0.03, 0.01, abs(rest.y - 0.165));
		float collar = smoothstep(0.016, 0.006, abs(rest.y - 0.595));
		// A belt with a gold buckle.
		float belt = smoothstep(0.032, 0.02, abs(rest.y - 0.4));
		float buckle = smoothstep(0.045, 0.035, length(vec2(rest.x, rest.y - 0.4))) * step(0.0, rest.z);
		// Stars: little gold dots scattered over the cloth, and fewer, larger ones lower down.
		float stars = dots(rest.xy * 17.0 + vec2(2.0, 5.0), 0.34) * smoothstep(0.2, 0.25, rest.y) * smoothstep(0.38, 0.34, rest.y);
		robe = mix(robe, trim, max(hem, collar) * 0.95);
		robe = mix(robe, vec3(0.32, 0.16, 0.08), belt * 0.9);
		robe = mix(robe, trim, buckle);
		robe = mix(robe, trim, stars * 0.85);
		body = mix(fabric, robe, m);
		rough = mix(0.8, 0.7, m);
	} else if (outfit == 2) {
		// Padded armour: a quilted jerkin over the lower body, diamonds stitched in a lighter thread, and a leather belt.
		float lower = smoothstep(0.585, 0.565, rest.y) * smoothstep(0.2, 0.235, rest.y) * smoothstep(0.56, 0.5, abs(rest.x));
		vec2 q = vec2(rest.x * 26.0, rest.y * 26.0);
		vec2 d = vec2(q.x + q.y, q.x - q.y);
		vec2 g = abs(fract(d * 0.5) - 0.5);
		float stitch = smoothstep(0.06, 0.02, min(g.x, g.y));
		float puff = 0.5 + 0.5 * cos((fract(d.x * 0.5) - 0.5) * 6.2832) * cos((fract(d.y * 0.5) - 0.5) * 6.2832);
		vec3 pad = mix(cloth, cloth_light, puff * 0.6);
		pad = mix(pad, trim, stitch * 0.55);
		float belt = smoothstep(0.03, 0.018, abs(rest.y - 0.36));
		pad = mix(pad, vec3(0.33, 0.19, 0.1), belt);
		float buckle = smoothstep(0.036, 0.028, length(vec2(rest.x, rest.y - 0.36))) * step(0.0, rest.z);
		pad = mix(pad, vec3(0.85, 0.78, 0.55), buckle);
		float edge = smoothstep(0.012, 0.004, abs(rest.y - 0.57));
		pad = mix(pad, vec3(0.33, 0.19, 0.1), edge * 0.9);
		body = mix(fabric, pad, lower);
		rough = mix(0.8, 0.9, lower);
	}
	if (debug > 0.5) {
		body = vec3(fract(rest.x * 5.0), fract(rest.y * 5.0), fract(rest.z * 5.0));
	}
	ALBEDO = body;
	NORMAL_MAP = texture(normal_texture, UV).xyz;
	EMISSION = mix(vec3(1.0), ALBEDO, 0.75) * clamp(smoothstep(0.6, 0.7, fresnel(1.0, NORMAL, VIEW)) * NORMAL.y, 0.0, 1.0) * 0.5 * fabric_glow;
	EMISSION += rim_colour * smoothstep(0.7, 0.97, fresnel(2.0, NORMAL, VIEW)) * 0.7 * rim_scale;
	EMISSION += trim * glow * 0.5 * smoothstep(0.3, 1.0, fresnel(1.4, NORMAL, VIEW));
	EMISSION = mix(EMISSION, vec3(3.0), flash);
	ALBEDO = mix(ALBEDO, vec3(0.0), flash);
	ROUGHNESS = rough;
	SPECULAR = 0.4;
}
