shader_type spatial;
#include "res://plush_common.gdshaderinc"
// The plush in the mine's light: a warm glow where the fabric catches the lanterns and a cool rim from the crystals behind it.
// The fabric glow is Tibo's. The miner's overalls are painted here, from each vertex's place in the plush's rest pose (plush.gd
// stores it in the vertex colour), so they stay on the body while the arms swing across it: canvas trousers, a bib, two straps
// with brass buttons and a pale reflective band round the belly.

uniform vec3 rim_colour : source_color = vec3(0.55, 0.78, 1.0);
uniform vec3 canvas : source_color = vec3(0.78, 0.4, 0.14);
uniform vec3 canvas_light : source_color = vec3(0.92, 0.55, 0.22);
uniform vec3 brass : source_color = vec3(1.0, 0.76, 0.25);
uniform vec3 reflective : source_color = vec3(0.9, 0.95, 0.8);
uniform float flash = 0.0;
const float WHITE_CAP = 0.78;

varying vec3 rest;

void vertex() {
	// Decode the rest-pose position plush.gd stored in the vertex colour.
	rest = vec3((COLOR.r - 0.5) * 2.0, COLOR.g * 1.4, COLOR.b - 0.5);
}

// 1 on the overalls, 0 on the plain plush: trousers, a bib and two straps, in the rest pose's own space.
float overalls_mask(vec3 p) {
	float on_body = 1.0 - smoothstep(0.44, 0.48, abs(p.x));
	float trousers = (1.0 - smoothstep(0.46, 0.5, p.y)) * on_body;
	float front = smoothstep(0.0, 0.08, p.z);
	float bib = (1.0 - smoothstep(0.58, 0.62, p.y)) * (1.0 - smoothstep(0.17, 0.2, abs(p.x))) * front * smoothstep(0.42, 0.46, p.y);
	float strap_x = abs(p.x) - (0.2 + (p.y - 0.58) * 0.9);
	float strap = (1.0 - smoothstep(0.035, 0.05, abs(strap_x))) * smoothstep(0.5, 0.54, p.y) * (1.0 - smoothstep(0.66, 0.7, p.y)) * front;
	return clamp(max(trousers, max(bib, strap)), 0.0, 1.0);
}

void fragment() {
	vec3 fabric = plush_colour(UV);
	// The arms are stretched when a plush reaches, which shows the dark seam the texture hides inside the joint; the arm
	// (out past the shoulder in the rest pose) takes the plain fabric colour instead.
	vec3 plain = texture(albedo_texture, vec2(0.01, 0.01)).rgb;
	float arm = smoothstep(0.44, 0.47, abs(rest.x)) * (1.0 - smoothstep(0.1, 0.25, dot(fabric, vec3(0.333))));
	fabric = mix(fabric, plain, arm);
	float m = overalls_mask(rest);
	// Canvas: a coarse weave in two tones, a stitched seam round the bib, a pale reflective band and two brass buttons.
	float weave = 0.5 + 0.5 * sin((rest.x + rest.y) * 380.0) * sin((rest.x - rest.y) * 380.0);
	vec3 cloth = mix(canvas, canvas_light, weave * 0.4);
	float seam = smoothstep(0.012, 0.0, abs(rest.y - 0.465)) * step(0.0, rest.z) * 0.6;
	cloth = mix(cloth, vec3(1.0, 0.85, 0.55), seam * m);
	float band = smoothstep(0.03, 0.022, abs(rest.y - 0.36)) * step(-0.05, rest.z);
	cloth = mix(cloth, reflective, band * 0.9);
	for (int i = 0; i < 2; i++) {
		float side = float(i) * 2.0 - 1.0;
		float d = length(rest.xy - vec2(side * 0.205, 0.585));
		float b = (1.0 - smoothstep(0.022, 0.027, d)) * step(0.0, rest.z);
		cloth = mix(cloth, brass, b);
	}
	vec3 body = mix(fabric, cloth, m);
	// The eye whites are the plush's brightest part: keep them under what the lights and the tonemap would push to white.
	body = min(body, vec3(WHITE_CAP));
	ALBEDO = body;
	NORMAL_MAP = texture(normal_texture, UV).xyz;
	EMISSION = mix(vec3(1.0), ALBEDO, 0.75) * clamp(smoothstep(0.6, 0.7, fresnel(1.0, NORMAL, VIEW)) * NORMAL.y, 0.0, 1.0) * 0.4;
	EMISSION += rim_colour * smoothstep(0.7, 0.97, fresnel(2.0, NORMAL, VIEW)) * 0.6;
	EMISSION = mix(EMISSION, vec3(3.0), flash);
	ALBEDO = mix(ALBEDO, vec3(0.0), flash);
	ROUGHNESS = mix(0.8, 0.9, m);
	SPECULAR = 0.4;
}
