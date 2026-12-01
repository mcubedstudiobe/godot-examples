shader_type spatial;
#include "res://noise.gdshaderinc"
// Raked garden soil: dark loam with pale crumbs and fine ridges. It is the surface the plush stands on.

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float big = fbm(p * 5.0);
	float crumb = vnoise(p * 34.0);
	float ridge = 0.5 + 0.5 * sin(p.x * 18.0 + big * 6.0);
	vec3 loam = mix(vec3(0.24, 0.14, 0.08), vec3(0.4, 0.25, 0.14), big);
	loam *= 0.88 + 0.22 * crumb;
	loam *= 0.94 + 0.08 * ridge;
	loam = mix(loam, vec3(0.55, 0.4, 0.26), smoothstep(0.86, 0.95, crumb) * 0.5);
	ALBEDO = loam;
	ROUGHNESS = 0.97;
	SPECULAR = 0.1;
}
