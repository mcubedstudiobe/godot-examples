// The plush's own colours and its eyes.
// The Godot Plush Character's shader is by Tibo (MIT, github.com/gtibo/Godot-Plush-Character);
// the eye states below are additions: blink closes the lids, lid holds them part closed, and wide
// opens the eyes, and gaze slides the pupils sideways (it needs the eyes opened wide, which gives the sample room to slide).

uniform sampler2D albedo_texture : source_color, repeat_disable;
uniform sampler2D normal_texture : hint_normal, repeat_disable;
uniform float blink = 0.0; // 0 open, 1 closed
uniform float lid = 0.0; // 0 open, 1 closed: a held eyelid, for a half-lidded annoyed or smug look
uniform float wide = 0.0; // 1 opens the eyes wide
uniform float gaze = 0.0; // -1 to 1: the pupils slide to one side, while the eyes are wide

// Both eyes sample this square of the texture; nothing else does.
const vec2 EYE_CENTER = vec2(0.1433, 0.1795);
const vec2 EYE_HALF = vec2(0.1376, 0.1339);

float fresnel(float amount, vec3 normal, vec3 view) {
	return pow(1.0 - clamp(dot(normalize(normal), normalize(view)), 0.0, 1.0), amount);
}

// Where the eye is sampled from: closer in when it is wide, so it looks bigger.
vec2 eye_sample(vec2 q) {
	return EYE_CENTER + (q * (1.0 - 0.5 * wide) + vec2(gaze * 0.3 * wide, 0.0)) * EYE_HALF;
}

vec3 eye(vec2 uv, vec3 color) {
	vec2 q = (uv - EYE_CENTER) / EYE_HALF;
	if (abs(q.x) > 1.0 || abs(q.y) > 1.0) {
		return color;
	}
	if (wide > 0.0) {
		color = texture(albedo_texture, eye_sample(q)).rgb;
	}
	if (q.y < -1.0 + 2.2 * max(blink, lid)) {
		// The eyelid: the plush's own fabric from a plain corner of the texture.
		return texture(albedo_texture, vec2(0.01, 0.01)).rgb;
	}
	return color;
}

vec3 plush_colour(vec2 uv) {
	vec3 colour = eye(uv, texture(albedo_texture, uv).rgb);
	// The eye whites are the plush's brightest part: take them down a little so the lights and the tonemap do not push them to white.
	return colour * mix(1.0, 0.84, smoothstep(0.85, 1.0, min(colour.r, min(colour.g, colour.b))));
}
