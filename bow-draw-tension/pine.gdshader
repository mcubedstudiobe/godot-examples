shader_type spatial;
#include "res://noise.gdshaderinc"
// A pine: tiers of needles in deep greens that catch the sun on top, over a brown trunk. The tree's own height (0 to 1,
// from its base to its tip, carried in the mesh's vertex colour alpha-free: the model is 1 unit tall) picks the trunk.
// Each instance's custom data nudges its green, so a row of pines is not one tree copied.

uniform vec3 needles : source_color = vec3(0.07, 0.3, 0.16);
uniform vec3 needles_light : source_color = vec3(0.3, 0.56, 0.2);
uniform vec3 bark : source_color = vec3(0.32, 0.2, 0.1);
uniform float trunk_top = 0.14;

varying vec3 lpos;
varying vec3 wpos;
varying float seed;

void vertex() {
	lpos = VERTEX;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	seed = INSTANCE_CUSTOM.r;
}

void fragment() {
	float tier = fract(lpos.y * 5.0);
	vec3 col;
	if (lpos.y < trunk_top) {
		col = bark * (0.8 + 0.4 * vnoise(vec2(atan(lpos.z, lpos.x) * 5.0, lpos.y * 30.0)));
	} else {
		float leaves = vnoise(wpos.xy * 9.0 + wpos.z * 5.0) * 0.6 + vnoise(wpos.xy * 21.0 - wpos.z * 7.0) * 0.4;
		float sun = clamp(NORMAL.y * 0.5 + 0.5, 0.0, 1.0);
		col = mix(needles, needles_light, clamp(leaves * 0.55 + sun * 0.5 - 0.12 + (seed - 0.5) * 0.3, 0.0, 1.0));
		col *= 0.8 + 0.25 * smoothstep(0.0, 1.0, tier);
	}
	ALBEDO = col;
	ROUGHNESS = 0.85;
	SPECULAR = 0.15;
}
