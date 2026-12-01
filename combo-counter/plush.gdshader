shader_type spatial;
#include "res://plush_common.gdshaderinc"
// The plush in the rooftop's light: a warm glow where the fabric catches the sun and a rim from the sunset behind
// it. The fabric glow is Tibo's. The outfits are painted here, from each vertex's place in the plush's rest pose
// (plush.gd stores it in the vertex colour), so they stay on the body while the arms move across it.

uniform int outfit = 0; // 0 boxing trunks, 1 padded sparring suit
uniform vec3 rim_colour : source_color = vec3(1.0, 0.62, 0.38);
uniform float flash = 0.0;
uniform float debug = 0.0;

varying vec3 rest;

void vertex() {
	rest = vec3((COLOR.r - 0.5) * 2.0, COLOR.g * 1.4, COLOR.b - 0.5);
}

void fragment() {
	vec3 fabric = plush_colour(UV);
	vec3 body = fabric;
	if (outfit == 1) {
		// The partner's padded suit: puffy diamond quilting over the lower body and the arms, orange with dark seams.
		float lower = smoothstep(0.58, 0.54, rest.y) * smoothstep(0.28, 0.32, rest.y) * smoothstep(0.52, 0.46, abs(rest.x));
		vec2 q = vec2(rest.x + rest.y, rest.x - rest.y) * 9.0;
		vec2 f = abs(fract(q) - 0.5);
		float edge = max(f.x, f.y);
		float seam = smoothstep(0.42, 0.5, edge);
		vec3 quilt = vec3(0.94, 0.6, 0.16) * (1.12 - 0.5 * smoothstep(0.0, 0.5, edge));
		quilt = mix(quilt, vec3(0.14, 0.11, 0.12), seam);
		body = mix(fabric, quilt, lower);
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
