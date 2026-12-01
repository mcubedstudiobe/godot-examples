shader_type spatial;
#include "res://noise.gdshaderinc"
// Weathered standing stone: grey-violet granite with pale lichen on the weather side, moss at the foot, rain streaks and
// a soft rim so the stones read against the dusk. Painted from the object's own position, so every stone differs.

uniform vec3 rock : source_color = vec3(0.34, 0.32, 0.38);
uniform vec3 rock_dark : source_color = vec3(0.17, 0.16, 0.22);
uniform vec3 lichen : source_color = vec3(0.62, 0.66, 0.42);
uniform vec3 moss : source_color = vec3(0.16, 0.3, 0.14);
uniform vec3 rim_colour : source_color = vec3(1.0, 0.55, 0.4);
uniform float seed = 0.0;

varying vec3 local;
varying vec3 world;

void vertex() {
	local = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 q = vec2(local.x + local.z, local.y) * 3.0 + vec2(seed * 13.0, seed * 7.0);
	float broad = fbm(q * 0.7);
	float fine = fbm(q * 5.0);
	vec3 col = mix(rock_dark, rock, smoothstep(0.25, 0.75, broad));
	col *= 0.85 + 0.3 * fine;
	// Rain streaks run down the faces.
	float streak = vnoise(vec2((local.x + local.z) * 9.0 + seed, local.y * 0.7));
	col *= 0.88 + 0.2 * streak;
	float patch = smoothstep(0.58, 0.78, fbm(q * 1.6 + 9.0));
	col = mix(col, lichen, patch * 0.55 * smoothstep(0.35, 1.2, local.y));
	col = mix(col, moss, (1.0 - smoothstep(0.0, 0.45, local.y)) * smoothstep(0.3, 0.7, fine) * 0.85);
	ALBEDO = col;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = rim_colour * f * 0.22;
}
