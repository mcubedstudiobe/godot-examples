shader_type spatial;
#include "res://plush_common.gdshaderinc"
// The plush under a low gold sun: the fabric glow is Tibo's, and a warm rim picks the body out against the dark trunks. The
// enemies are the same plush dyed another colour (`dye`): the fabric takes the dye through its own light and dark, and the
// eyes keep their own colours.
//   flash   a quick burst toward white, for a hit that must be seen
//   hurt    a warm red wash that leaves the plush readable (the side touch)

uniform vec3 dye : source_color = vec3(1.0, 1.0, 1.0);
uniform float dye_amount = 0.0;
uniform vec3 rim_colour : source_color = vec3(1.0, 0.72, 0.38);
uniform float rim_scale = 1.0;
uniform float flash = 0.0;
uniform float hurt = 0.0;

void fragment() {
	vec3 fabric = plush_colour(UV);
	// The arms are stretched when a plush moves them, which shows the dark seam the texture hides inside the joint; the
	// fabric there takes the plain colour instead.
	vec3 plain = texture(albedo_texture, vec2(0.01, 0.01)).rgb;
	vec2 q = (UV - EYE_CENTER) / EYE_HALF;
	float in_eye = step(abs(q.x), 1.0) * step(abs(q.y), 1.0);
	float luma = dot(fabric, vec3(0.299, 0.587, 0.114));
	float lidded = in_eye * step(q.y, -1.0 + 2.2 * max(blink, lid));
	float dyed = max(1.0 - in_eye, lidded) * dye_amount;
	fabric = mix(fabric, dye * (0.25 + luma * 1.55), dyed);
	vec3 body = fabric;
	body = mix(body, vec3(1.0, 0.36, 0.3), hurt * 0.5);
	ALBEDO = body;
	NORMAL_MAP = texture(normal_texture, UV).xyz;
	EMISSION = mix(vec3(1.0), ALBEDO, 0.75) * clamp(smoothstep(0.6, 0.7, fresnel(1.0, NORMAL, VIEW)) * NORMAL.y, 0.0, 1.0) * 0.5;
	EMISSION += rim_colour * smoothstep(0.7, 0.97, fresnel(2.0, NORMAL, VIEW)) * 0.6 * rim_scale;
	EMISSION += vec3(0.22, 0.02, 0.01) * hurt;
	EMISSION = mix(EMISSION, vec3(2.4), flash);
	ALBEDO = mix(ALBEDO, vec3(0.0), flash);
	ROUGHNESS = 0.8;
	SPECULAR = 0.4;
}
