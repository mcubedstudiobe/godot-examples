shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
#include "res://noise.gdshaderinc"
// A tree's canopy as one soft round mass: deep green below and gold-green where the low sun catches the top, with leaf-clump
// mottling. Each instance's custom data holds its hue shift.

varying vec3 local;
varying float hue;

void vertex() {
	local = VERTEX;
	hue = INSTANCE_CUSTOM.x;
}

void fragment() {
	vec3 world_normal = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float up = world_normal.y * 0.5 + 0.5;
	float clump = fbm(local.xy * 5.0 + local.z * 3.0 + hue * 20.0);
	vec3 deep = vec3(0.06, 0.18, 0.12);
	vec3 sunny = vec3(0.3, 0.46, 0.16);
	vec3 col = mix(deep, sunny, smoothstep(0.35, 1.0, up) * (0.5 + 0.7 * clump));
	col = mix(col, col * vec3(1.15, 1.0, 0.8), hue * 0.5);
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
