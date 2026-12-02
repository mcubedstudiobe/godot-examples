shader_type spatial;
#include "res://noise.gdshaderinc"
// Polished honey wood: long soft grain along the mesh's own Y axis (or X with `along_x`), with a faint lighter sheen. Three
// noise octaves in object space, so the grain stays put as the thing moves.

uniform vec3 light_wood : source_color = vec3(0.86, 0.55, 0.28);
uniform vec3 dark_wood : source_color = vec3(0.62, 0.34, 0.16);
uniform float grain_scale = 22.0;
uniform float gloss = 0.42;
uniform bool along_x = false;

varying vec3 obj;

void vertex() {
	obj = VERTEX;
}

void fragment() {
	vec2 q = along_x ? vec2(obj.y * grain_scale * 1.6, obj.x * 3.0) : vec2(obj.x * grain_scale * 1.6, obj.y * 3.0);
	q += vec2(obj.z * 5.0, 0.0);
	float g = fbm(q + vec2(0.0, fbm(q * 0.6) * 3.0));
	float rings = smoothstep(0.35, 0.65, g);
	vec3 c = mix(light_wood, dark_wood, rings * 0.55);
	ALBEDO = c;
	ROUGHNESS = gloss;
	SPECULAR = 0.55;
}
