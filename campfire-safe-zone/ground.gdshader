shader_type spatial;
render_mode diffuse_burley;
#include "res://noise.gdshaderinc"
// The forest floor: dark moss and needles, trodden earth round the camp and a faint trail from the fog to the fire. Everything is
// worked out from the world position, so the ground needs no texture.

uniform vec3 camp_at = vec3(0.9, 0.0, -0.1);
uniform vec3 trail_from = vec3(-4.0, 0.0, -4.0);
uniform vec3 trail_to = vec3(-1.2, 0.0, -0.5);
uniform vec3 moss : source_color = vec3(0.1, 0.17, 0.14);
uniform vec3 earth : source_color = vec3(0.26, 0.18, 0.13);
uniform vec3 needles : source_color = vec3(0.3, 0.18, 0.1);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float segment_distance(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	return length(p - (a + ab * t));
}

void fragment() {
	vec2 p = world.xz;
	float broad = fbm(p * 0.35);
	float fine = fbm(p * 2.6 + 4.0);
	vec3 col = mix(moss * 0.7, moss * 1.5, broad);
	col = mix(col, needles * 0.55, smoothstep(0.55, 0.8, fbm(p * 1.1 + 9.0)) * 0.6);
	col += needles * 0.18 * dots(p * 5.0, 0.28);
	float trodden = smoothstep(3.3, 0.9, distance(p, camp_at.xz));
	float trail = smoothstep(0.75, 0.2, segment_distance(p, trail_from.xz + vec2(sin(p.y * 0.9) * 0.25, 0.0), trail_to.xz));
	col = mix(col, earth * (0.7 + 0.6 * fine), clamp(trodden * 0.85 + trail * 0.7, 0.0, 1.0));
	col *= 0.82 + 0.36 * fine;
	ALBEDO = col;
	ROUGHNESS = 0.96;
	SPECULAR = 0.12;
}
