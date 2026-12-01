shader_type spatial;
#include "res://noise.gdshaderinc"
// A clipped hedge or tree crown: dense leaf-sized speckle in several greens, lit from the top. It sits far enough back
// to be softened by the depth of field, so it only has to read as leaves.

uniform vec3 base : source_color = vec3(0.14, 0.4, 0.14);
uniform vec3 light : source_color = vec3(0.36, 0.66, 0.2);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float leaves = vnoise(wpos.xy * 7.0 + wpos.z * 3.0) * 0.6 + vnoise(wpos.xy * 15.0 - wpos.z * 5.0) * 0.4;
	float tone = fbm(wpos.xy * 0.6 + wpos.z);
	vec3 col = mix(base, light, clamp(leaves * 0.8 + tone * 0.4 - 0.15, 0.0, 1.0));
	ALBEDO = col;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}
