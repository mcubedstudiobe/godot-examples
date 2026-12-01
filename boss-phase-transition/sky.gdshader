shader_type sky;
#include "res://noise.gdshaderinc"
// The ember sky over the forge: a dark plum overhead, a furnace glow along the horizon, a far volcano cone with a
// glowing mouth and a column of smoke leaning off it, and slow bands of ash cloud lit red from below.

uniform vec3 zenith : source_color = vec3(0.07, 0.04, 0.11);
uniform vec3 mid : source_color = vec3(0.34, 0.1, 0.13);
uniform vec3 horizon : source_color = vec3(0.85, 0.34, 0.12);
uniform float cone_azimuth = 0.28;

void sky() {
	vec3 dir = EYEDIR;
	float up = clamp(dir.y, -0.2, 1.0);
	float az = atan(dir.x, -dir.z);
	vec3 col = mix(horizon, mid, smoothstep(0.0, 0.2, up));
	col = mix(col, zenith, smoothstep(0.12, 0.7, up));
	// Ash cloud: bands of dark smoke across the sky, lit red along their lower edge.
	float cloud = fbm(vec2(az * 2.2 + TIME * 0.01, up * 6.0) + vec2(3.0, 0.0));
	float body = smoothstep(0.45, 0.7, cloud) * smoothstep(0.02, 0.2, up);
	vec3 lit = mix(vec3(0.03, 0.02, 0.035), vec3(0.6, 0.15, 0.07), smoothstep(0.7, 0.45, cloud) * (1.0 - up));
	col = mix(col, lit, body * 0.8);
	// The volcano: a cone of the horizon's own colour darkened to a silhouette, with a glowing mouth at its tip.
	float da = az - cone_azimuth;
	float peak = 0.215;
	float cone_top = peak - abs(da) * 0.55 - 0.05 * fbm(vec2(da * 8.0, 1.0));
	float on_cone = smoothstep(0.004, -0.004, up - cone_top) * smoothstep(0.7, 0.0, abs(da));
	col = mix(col, vec3(0.03, 0.015, 0.02), on_cone);
	float mouth = smoothstep(0.035, 0.0, length(vec2(da * 1.0, up - peak + 0.012)));
	col += vec3(1.0, 0.55, 0.15) * mouth * 1.3;
	// A column of smoke leaning away from the mouth.
	vec2 sp = vec2(da - (up - peak) * 0.45, up - peak);
	float column = smoothstep(0.1 + sp.y * 0.5, 0.0, abs(sp.x)) * smoothstep(0.0, 0.05, sp.y) * smoothstep(0.7, 0.1, sp.y);
	float churn = fbm(vec2(sp.x * 9.0, sp.y * 5.0 - TIME * 0.03));
	col = mix(col, vec3(0.05, 0.03, 0.04) + vec3(0.25, 0.08, 0.04) * churn * (1.0 - sp.y), column * smoothstep(0.3, 0.7, churn + 0.3) * 0.85);
	// Below the horizon: dark ground haze.
	col = mix(col, vec3(0.05, 0.025, 0.025), smoothstep(0.0, -0.15, dir.y));
	COLOR = col;
}
