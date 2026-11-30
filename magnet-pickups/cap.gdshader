shader_type spatial;
#include "res://noise.gdshaderinc"
// A glowing mushroom cap: a soft body colour with lighter spots, ribbed gills underneath that
// glow the strongest, a bright edge, and a slow pulse that is different for every mushroom.

uniform vec3 body : source_color = vec3(0.8, 0.2, 0.5);
uniform vec3 spot : source_color = vec3(1.0, 0.75, 0.85);
uniform vec3 glow : source_color = vec3(1.0, 0.3, 0.65);
uniform float spots = 1.0;
uniform float pulse_rate = 0.6;

varying vec3 local;
varying vec3 local_normal;
varying float seed;

void vertex() {
	local = VERTEX;
	local_normal = NORMAL;
	vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	seed = fract(origin.x * 0.137 + origin.z * 0.291);
}

void fragment() {
	float under = smoothstep(-0.1, -0.5, local_normal.y);
	float ang = atan(local.z, local.x);
	float cells = dots(local.xz * 2.2 * spots + seed * 10.0, 0.42) + dots(local.xz * 4.1 * spots + 7.0 + seed * 3.0, 0.3);
	cells = clamp(cells, 0.0, 1.0) * (1.0 - under);
	float gills = 0.5 + 0.5 * sin(ang * 46.0);
	vec3 col = mix(body, spot, cells);
	col = mix(col, body * 0.35, under * gills);
	ALBEDO = col;
	float pulse = 0.8 + 0.2 * sin(TIME * pulse_rate + seed * 6.28);
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.5);
	EMISSION = glow * pulse * (0.18 + 0.7 * cells + 0.8 * under * (0.5 + 0.5 * gills) + 0.7 * rim);
	ROUGHNESS = 0.42;
	SPECULAR = 0.6;
	BACKLIGHT = glow * 0.25;
}
