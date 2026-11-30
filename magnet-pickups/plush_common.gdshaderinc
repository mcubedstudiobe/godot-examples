// The plush's own colours and its eyes.
// The Godot Plush Character's shader is by Tibo (MIT, github.com/gtibo/Godot-Plush-Character);
// the eye states below are additions: blink closes the lids, wide opens the eyes, and greed
// turns the pupils into glowing gold.

uniform sampler2D albedo_texture : source_color, repeat_disable;
uniform sampler2D normal_texture : hint_normal, repeat_disable;
uniform float blink = 0.0; // 0 open, 1 closed
uniform float wide = 0.0; // 1 opens the eyes wide
uniform float greed = 0.0; // 1 makes the pupils glow gold

// Both eyes sample this square of the texture; nothing else does.
const vec2 EYE_CENTER = vec2(0.1433, 0.1795);
const vec2 EYE_HALF = vec2(0.1376, 0.1339);
const vec3 GOLD = vec3(1.0, 0.74, 0.16);

float fresnel(float amount, vec3 normal, vec3 view) {
	return pow(1.0 - clamp(dot(normalize(normal), normalize(view)), 0.0, 1.0), amount);
}

// Where the eye is sampled from: closer in when it is wide, so it looks bigger.
vec2 eye_sample(vec2 q) {
	return EYE_CENTER + q * (1.0 - 0.22 * wide) * EYE_HALF;
}

vec3 eye(vec2 uv, vec3 color) {
	vec2 q = (uv - EYE_CENTER) / EYE_HALF;
	if (abs(q.x) > 1.0 || abs(q.y) > 1.0) {
		return color;
	}
	if (wide > 0.0) {
		color = texture(albedo_texture, eye_sample(q)).rgb;
	}
	if (q.y < -1.0 + 2.2 * blink) {
		// The eyelid: the plush's own fabric from a plain corner of the texture.
		return texture(albedo_texture, vec2(0.01, 0.01)).rgb;
	}
	return color;
}

// 1 on the dark pupils of an open eye, 0 everywhere else.
float pupil(vec2 uv) {
	vec2 q = (uv - EYE_CENTER) / EYE_HALF;
	if (abs(q.x) > 1.0 || abs(q.y) > 1.0 || q.y < -1.0 + 2.2 * blink) {
		return 0.0;
	}
	vec3 c = texture(albedo_texture, eye_sample(q)).rgb;
	return 1.0 - smoothstep(0.08, 0.3, dot(c, vec3(0.299, 0.587, 0.114)));
}

vec3 plush_colour(vec2 uv) {
	return eye(uv, texture(albedo_texture, uv).rgb);
}
