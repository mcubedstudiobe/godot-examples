shader_type spatial;
#include "res://plush_common.gdshaderinc"
#include "res://crowd_pop.gdshaderinc"
// One shader for every spectator, so the crowd is one material and one set of compiled shaders. What differs from fan to fan is an instance uniform:
// the colour the fabric is dyed (`dye`), the moment it was seated (`born`) and where it is in its sway (`phase`). The fabric, the eyes and the glow are the plush's own.

instance uniform vec3 dye : source_color = vec3(1.0, 1.0, 1.0);
uniform float dye_amount = 0.85;
uniform vec3 rim_colour : source_color = vec3(0.8, 0.88, 1.0);
uniform float rim_strength = 0.45;
uniform float glow_scale = 0.8;

varying vec3 rest;

void vertex() {
	rest = vec3((COLOR.r - 0.5) * 2.0, COLOR.g * 1.4, COLOR.b - 0.5);
	VERTEX = crowd_vertex(VERTEX);
}

void fragment() {
	vec3 fabric = plush_colour(UV);
	vec3 plain = texture(albedo_texture, vec2(0.01, 0.01)).rgb;
	float arm = smoothstep(0.44, 0.47, abs(rest.x)) * (1.0 - smoothstep(0.1, 0.25, dot(fabric, vec3(0.333))));
	fabric = mix(fabric, plain, arm);
	vec2 q = (UV - EYE_CENTER) / EYE_HALF;
	float on_eye = 1.0 - smoothstep(0.74, 0.82, length(q));
	float lum = dot(fabric, vec3(0.299, 0.587, 0.114));
	vec3 dyed = dye * (0.35 + 0.9 * lum);
	ALBEDO = mix(fabric, dyed, dye_amount * (1.0 - on_eye));
	NORMAL_MAP = texture(normal_texture, UV).xyz;
	EMISSION = mix(vec3(1.0), ALBEDO, 0.75) * clamp(smoothstep(0.6, 0.7, fresnel(1.0, NORMAL, VIEW)) * NORMAL.y, 0.0, 1.0) * 0.5 * glow_scale;
	EMISSION += rim_colour * smoothstep(0.7, 0.97, fresnel(2.0, NORMAL, VIEW)) * rim_strength;
	ROUGHNESS = 0.85;
	SPECULAR = 0.35;
}
