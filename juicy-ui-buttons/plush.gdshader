shader_type spatial;
// The Godot Plush Character's own shader (Tibo, MIT, github.com/gtibo/Godot-Plush-Character)
// with four additions: gaze moves the pupils, hue_shift turns the plush's blue around the colour wheel and
// saturation strengthens the result, so two plushes in one scene read as different
// characters. Eyes stay black and white; blink closes them and dead turns them into X's. flash washes the whole plush to pure white for a hit.

uniform sampler2D albedo_texture : source_color, repeat_disable;
uniform sampler2D normal_texture : hint_normal, repeat_disable;
uniform float hue_shift = 0.0; // in turns: 0.5 is the opposite colour
uniform float saturation = 1.0;
uniform float blink = 0.0; // 0 open, 1 closed
uniform float dead = 0.0; // 1 draws X's for eyes
uniform float flash = 0.0; // 1 is pure white
uniform vec2 gaze = vec2(0.0); // where the pupils look: x right, y down, each from -1 to 1

// Both eyes sample this square of the texture; nothing else does.
const vec2 EYE_CENTER = vec2(0.1433, 0.1795);
const vec2 EYE_HALF = vec2(0.1376, 0.1339);
// The eye square in texture pixels, measured from its centre: half its size, the eyeball's centre
// and radius, and the pupil's resting centre and radius. The pupil shrinks a little as it moves,
// so it has room to slide inside the white.
const vec2 EYE_PX = vec2(70.5, 68.5);
const vec2 BALL_CENTER = vec2(-9.0, 4.0);
const float BALL_RADIUS = 44.0;
const float PUPIL_REST_RADIUS = 31.5;
const float PUPIL_MOVING_RADIUS = 26.0;
const vec2 PUPIL_REST = vec2(-16.5, 6.5);
const float PUPIL_TRAVEL = 12.0;

float fresnel(float amount, vec3 normal, vec3 view) {
	return pow(1.0 - clamp(dot(normalize(normal), normalize(view)), 0.0, 1.0), amount);
}

vec3 rotate_hue(vec3 color, float turns) {
	// Rotate around the grey axis; greys, black and white do not move.
	float a = turns * 6.2831853;
	vec3 k = vec3(0.57735);
	return color * cos(a) + cross(k, color) * sin(a) + k * dot(k, color) * (1.0 - cos(a));
}

vec3 eye(vec2 uv, vec3 color) {
	vec2 q = (uv - EYE_CENTER) / EYE_HALF;
	if (abs(q.x) > 1.0 || abs(q.y) > 1.0) {
		return color;
	}
	if (dead > 0.5 && length(q) < 0.8) {
		// A white eye with a bold black X across it.
		float stroke = min(abs(q.x - q.y), abs(q.x + q.y)) * 0.7071;
		return (stroke < 0.13 && max(abs(q.x), abs(q.y)) < 0.5) ? vec3(0.0) : vec3(1.0);
	}
	vec2 p = q * EYE_PX;
	if (length(p - BALL_CENTER) < BALL_RADIUS) {
		float g = min(length(gaze), 1.0);
		float radius = mix(PUPIL_REST_RADIUS, PUPIL_MOVING_RADIUS, g);
		vec2 off = PUPIL_REST + gaze * PUPIL_TRAVEL - BALL_CENTER;
		float limit = BALL_RADIUS - 3.0 - radius;
		if (length(off) > limit) {
			off = normalize(off) * limit;
		}
		color = vec3(smoothstep(radius - 1.0, radius + 1.0, length(p - BALL_CENTER - off)));
	}
	if (q.y < -1.0 + 2.2 * blink) {
		// The eyelid: the plush's own fabric from a plain corner of the texture.
		return texture(albedo_texture, vec2(0.01, 0.01)).rgb;
	}
	return color;
}

void fragment() {
	vec3 body = rotate_hue(eye(UV, texture(albedo_texture, UV).rgb), hue_shift);
	ALBEDO = clamp(mix(vec3(dot(body, vec3(0.299, 0.587, 0.114))), body, saturation), 0.0, 1.0);
	NORMAL_MAP = texture(normal_texture, UV).xyz;
	EMISSION = mix(vec3(1.0), ALBEDO, 0.75) * clamp(smoothstep(0.6, 0.7, fresnel(1.0, NORMAL, VIEW)) * NORMAL.y, 0.0, 1.0) * 2.0;
	EMISSION = mix(EMISSION, vec3(3.0), flash);
	ALBEDO = mix(ALBEDO, vec3(0.0), flash);
	ROUGHNESS = 0.7;
	SPECULAR = 0.8;
}
