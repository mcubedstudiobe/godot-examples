shader_type spatial;
render_mode cull_disabled;
#include "res://noise.gdshaderinc"
// The drumhead. It is a disc of rings, bent in the vertex stage so the light catches the bend. Three things move it:
//   dent    a taut skin takes the weight in the middle: below zero it is pushed in, above zero it bulges up
//   age     seconds since the launch: a ripple runs out from the middle in rings that die away
//   amp     how strong that ripple is
// The painted star sits at the middle, and the rings of paint warp with the skin, so the ripple reads.

uniform float dent = 0.0;
uniform float age = 10.0;
uniform float amp = 0.05;
uniform float radius = 0.8;
uniform vec3 skin : source_color = vec3(0.93, 0.85, 0.68);
uniform vec3 red : source_color = vec3(0.72, 0.08, 0.1);
uniform vec3 gold : source_color = vec3(0.95, 0.72, 0.25);
const float WAVES = 9.0;       // rings per unit of radius inside the pulse
const float FRONT_SPEED = 3.0; // how fast the pulse runs out, in radii per second
const float PULSE_WIDTH = 0.17;
const float DECAY = 3.0;
varying float lift;   // how far this bit of skin is pushed in or bulged, in metres (the dent and the ripple together)
varying float ripple; // the ripple alone

float envelope() {
	return amp * exp(-age * DECAY) * smoothstep(0.0, 0.03, age);
}

// Height and slope with distance from the middle (r runs 0 to 1).
vec3 shape(float r) {
	float e = envelope();
	// One pulse runs out from the middle: a crest with a soft trough on each side, so the rings are gentle and nothing is filled in.
	float x = r - age * FRONT_SPEED;
	float pulse = exp(-x * x / (2.0 * PULSE_WIDTH * PULSE_WIDTH));
	float fade = 1.0 - 0.45 * r;
	// The pulse starts a little way out from the middle, so there is no spot at the centre where it begins.
	float window = smoothstep(0.0, 0.2, r);
	float h = e * cos(WAVES * x) * pulse * fade * window;
	float dh = -e * WAVES * sin(WAVES * x) * pulse * fade * window;
	float wave = h;
	// The skin's own bend: pushed in or bulged up, most at the middle, none at the hoop.
	float bowl = (1.0 - r * r);
	h += dent * 0.075 * bowl;
	dh += dent * 0.075 * (-2.0 * r);
	return vec3(h, dh, wave);
}

void vertex() {
	float r = clamp(length(VERTEX.xz) / radius, 0.0, 1.0);
	vec3 w = shape(r);
	float edge = smoothstep(1.0, 0.9, r);
	VERTEX.y += w.x * edge;
	vec2 dir = normalize(VERTEX.xz + vec2(0.0001));
	vec2 slope = dir * (w.y * edge / radius) * 0.3;
	NORMAL = normalize(vec3(-slope.x, 1.0, -slope.y));
	lift = w.x * edge;
	ripple = w.z * edge;
}

// A five-pointed star: the distance to its outline, below zero inside. `r` is the outer radius, `rf` the inner ratio.
float star(vec2 p, float r, float rf) {
	const vec2 k1 = vec2(0.809016994375, -0.587785252292);
	const vec2 k2 = vec2(-k1.x, k1.y);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= r;
	vec2 ba = rf * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float r = length(q);
	float fibre = fbm(UV * 70.0);
	vec3 col = skin * (0.92 + 0.12 * fibre);
	// Painted rings near the rim and a star in the middle.
	float ring = smoothstep(0.03, 0.012, abs(r - 0.82)) + smoothstep(0.02, 0.008, abs(r - 0.7)) * 0.7;
	col = mix(col, red, clamp(ring, 0.0, 1.0));
	float s = star(vec2(q.x, q.y), 0.5, 0.45);
	col = mix(col, gold, smoothstep(0.012, -0.012, s) * 0.95);
	// The skin is thin: the light shines through a little where it bulges.
	// The rings read as soft light and dark bands of the skin as the wave passes.
	ALBEDO = col * (1.0 + clamp(ripple * 2.6, -0.26, 0.26) + clamp(lift * 0.8, -0.08, 0.08));
	ROUGHNESS = 0.55;
	SPECULAR = 0.5;
	EMISSION = col * 0.02;
}
