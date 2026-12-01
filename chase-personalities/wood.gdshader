shader_type spatial;
#include "res://noise.gdshaderinc"
// Planks: boards running along the object's local X, each its own warm brown, with a dark seam between and a little grain.
// Crates, stall counters, posts and barrels use it, so the square's wood all matches.

uniform vec3 tone : source_color = vec3(0.55, 0.36, 0.2);
uniform float plank = 0.22;
uniform float grain = 1.0;

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float across = abs(NORMAL.y) > 0.8 ? local.z : local.y;
	float id = floor(across / plank);
	float f = fract(across / plank);
	float r = hash21(vec2(id, 4.0));
	float g = fbm(vec2(local.x * 3.0 + id * 7.0, across * 40.0));
	vec3 c = tone * (0.8 + 0.4 * r) * (0.92 + 0.16 * g * grain);
	float seam = smoothstep(0.0, 0.05, min(f, 1.0 - f));
	ALBEDO = c * (0.55 + 0.45 * seam);
	ROUGHNESS = 0.75;
}
