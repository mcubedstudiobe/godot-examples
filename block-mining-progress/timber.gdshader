shader_type spatial;
#include "res://hash.gdshaderinc"
// Mine timber: rough-sawn pine with a long grain, knots and darker weathered ends. The grain runs along the mesh's own y axis,
// so a post and a beam only differ by how the node is turned.

uniform vec3 pale : source_color = vec3(0.36, 0.26, 0.17);
uniform vec3 deep : source_color = vec3(0.16, 0.11, 0.08);

varying vec3 pos;

void vertex() {
	pos = VERTEX;
}

float hash(vec2 c) {
	return hash2(c);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float across = pos.x * 9.0 + pos.z * 7.0;
	float grain = vnoise(vec2(across * 2.5, pos.y * 1.4)) * 0.6 + vnoise(vec2(across * 9.0, pos.y * 3.0)) * 0.4;
	float rings = 0.5 + 0.5 * sin(across * 6.0 + grain * 7.0);
	vec3 col = mix(deep, pale, 0.25 + 0.55 * grain);
	col = mix(col, deep, rings * 0.28);
	float knot = smoothstep(0.1, 0.0, length(vec2(vnoise(vec2(pos.x * 2.0, pos.y * 0.6)) - 0.5, vnoise(vec2(pos.z * 2.0 + 5.0, pos.y * 0.6 + 3.0)) - 0.5)) - 0.05);
	col = mix(col, deep * 0.5, knot * 0.35);
	ALBEDO = col;
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
}
