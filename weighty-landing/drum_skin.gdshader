shader_type spatial;
render_mode cull_disabled;
#include "res://noise.gdshaderinc"
// The drumhead. A landing sets `age` to zero and `amp` to the strength of the hit: the skin dents
// under the plush and rings outwards in circles that die away. Normals follow the same wave, so
// the light slides across it.

uniform float age = 10.0;
uniform float amp = 0.0;
uniform float radius = 1.2;
uniform vec3 skin : source_color = vec3(0.5, 0.46, 0.4);
const float WAVES = 20.0;
const float SPEED = 34.0;
const float DECAY = 2.8;
varying float lift;

// Height and its slope with distance from the middle (r runs 0 to 1).
vec2 wave(float r) {
	float envelope = amp * exp(-age * DECAY);
	float phase = r * WAVES - age * SPEED;
	float fade = 1.0 - 0.55 * r;
	float h = envelope * sin(phase) * fade * 0.5;
	float dh = envelope * (cos(phase) * WAVES * fade - sin(phase) * 0.55) * 0.5;
	// The dent where the plush came down, springing back.
	float dent = amp * exp(-age * 6.0) * 0.8;
	h -= dent * (1.0 - r * r);
	dh += dent * 2.0 * r;
	return vec2(h, dh);
}

void vertex() {
	float r = clamp(length(VERTEX.xz) / radius, 0.0, 1.0);
	vec2 w = wave(r);
	float edge = smoothstep(1.0, 0.85, r);
	VERTEX.y += w.x * edge;
	vec2 dir = normalize(VERTEX.xz + vec2(0.0001));
	vec2 slope = dir * (w.y * edge / radius);
	NORMAL = normalize(vec3(-slope.x, 1.0, -slope.y));
	lift = w.x * edge;
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float fibre = fbm(UV * 90.0);
	ALBEDO = skin * (0.93 + 0.12 * fibre) * (1.0 + lift * 1.2);
	ROUGHNESS = 0.5;
	SPECULAR = 0.55;
	SSS_STRENGTH = 0.0;
}
