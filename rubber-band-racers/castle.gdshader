shader_type spatial;
render_mode cull_back;
#include "res://noise.gdshaderinc"
// Packed sand for sandcastles: smooth and chunky, a fine grain from the world position, damper and darker toward the
// foot of each piece (the object's own height), and a little lighter on top where it has dried in the sun.

uniform vec3 dry : source_color = vec3(0.93, 0.80, 0.56);
uniform vec3 damp : source_color = vec3(0.72, 0.56, 0.36);
uniform float foot = 0.22;

varying vec3 wpos;
varying float lift;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lift = VERTEX.y;
}

void fragment() {
	float grain = vnoise(wpos.xz * 22.0 + wpos.y * 17.0) * 0.5 + vnoise(wpos.xz * 7.0 + wpos.y * 5.0) * 0.5;
	float wet = 1.0 - smoothstep(0.0, foot, lift);
	vec3 col = mix(dry, damp, wet * 0.8);
	col *= 0.95 + 0.1 * grain;
	ALBEDO = col;
	ROUGHNESS = mix(0.92, 0.55, wet);
	SPECULAR = 0.25;
}
