// The plush's own colours and its eyes.
// The Godot Plush Character's shader is by Tibo (MIT, github.com/gtibo/Godot-Plush-Character);
// the eye states below are additions: blink closes the lids, lid holds them part closed, and wide
// opens the eyes.

uniform sampler2D albedo_texture : source_color, repeat_disable;
uniform sampler2D normal_texture : hint_normal, repeat_disable;
uniform float blink = 0.0; // 0 open, 1 closed
uniform float lid = 0.0; // 0 open, 1 closed: a held eyelid, for a half-lidded annoyed or smug look
uniform float wide = 0.0; // 1 opens the eyes wide

// Both eyes sample this square of the texture; nothing else does.
const vec2 EYE_CENTER = vec2(0.1433, 0.1795);
const vec2 EYE_HALF = vec2(0.1376, 0.1339);

float fresnel(float amount, vec3 normal, vec3 view) {
	return pow(1.0 - clamp(dot(normalize(normal), normalize(view)), 0.0, 1.0), amount);
}

// An eye opened wide: the fabric around it, a bigger white with a thick dark rim and a small pupil, which is what a
// gasp looks like. Drawn from shapes inside the eye's own square of the texture.
vec3 wide_eye(vec2 q, vec3 color) {
	vec3 fabric = texture(albedo_texture, vec2(0.01, 0.01)).rgb;
	float r = length(q);
	float radius = mix(0.72, 0.95, wide);
	float aa = 0.025;
	vec3 inner = mix(vec3(0.03, 0.03, 0.05), vec3(1.0), smoothstep(radius - 0.08, radius - 0.08 - aa, r));
	float pupil = smoothstep(radius * 0.4, radius * 0.4 - aa, length(q - vec2(0.02, -0.03)));
	inner = mix(inner, vec3(0.03, 0.03, 0.05), pupil);
	float glint = smoothstep(0.075, 0.05, length(q - vec2(0.17, 0.16)));
	inner = mix(inner, vec3(1.0), glint * pupil);
	vec3 shape = mix(fabric, inner, smoothstep(radius, radius - aa, r));
	return mix(color, shape, smoothstep(0.05, 0.35, wide));
}

vec3 eye(vec2 uv, vec3 color) {
	vec2 q = (uv - EYE_CENTER) / EYE_HALF;
	if (abs(q.x) > 1.0 || abs(q.y) > 1.0) {
		return color;
	}
	if (wide > 0.0) {
		color = wide_eye(q, color);
	}
	if (q.y < -1.0 + 2.2 * max(blink, lid)) {
		// The eyelid: the plush's own fabric from a plain corner of the texture.
		return texture(albedo_texture, vec2(0.01, 0.01)).rgb;
	}
	return color;
}

vec3 plush_colour(vec2 uv) {
	return eye(uv, texture(albedo_texture, uv).rgb);
}
