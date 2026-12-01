shader_type spatial;
render_mode cull_back;
#include "res://noise.gdshaderinc"
// Beach sand, drawn from the world position alone so it never tiles and holds still as the camera moves: a warm dry sand with
// slow patches of tone, a fine grain, soft wind ripples that come and go in drifts, and a wet, darker, glossier band that
// follows the height down to the waterline. The grain and the ripples fade out with distance so the far beach stays calm.

uniform vec3 dry : source_color = vec3(0.91, 0.78, 0.55);
uniform vec3 pale : source_color = vec3(0.95, 0.84, 0.62);
uniform vec3 damp : source_color = vec3(0.70, 0.55, 0.36);
uniform vec3 wet : source_color = vec3(0.44, 0.34, 0.23);
uniform vec3 seabed : source_color = vec3(0.45, 0.50, 0.44);
uniform float sea_level = -0.32;
uniform vec2 wind = vec2(0.83, 0.56);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float faded = smoothstep(14.0, 48.0, -VERTEX.z);
	// Broad tone: pale drifts and warmer hollows.
	float tone = fbm(p * 0.04 + 5.0);
	float blotch = fbm(p * 0.3 + 11.0);
	vec3 col = mix(dry, pale, smoothstep(0.3, 0.75, tone));
	col *= 0.97 + 0.06 * blotch;
	// Fine grain, faded with distance.
	float grain = vnoise(p * 30.0) * 0.6 + vnoise(p * 9.0) * 0.4;
	col *= 1.0 + (grain - 0.5) * 0.09 * (1.0 - faded);
	// Dampness from the height: dry above, a darker damp band, then the wet sand at the waterline, then the seabed.
	float damp_k = smoothstep(-0.01, -0.14, wpos.y);
	float wet_k = smoothstep(sea_level + 0.16, sea_level - 0.02, wpos.y);
	float under = smoothstep(sea_level, sea_level - 1.4, wpos.y);
	col = mix(col, damp, damp_k * 0.8);
	col = mix(col, wet, wet_k * 0.85);
	col = mix(col, seabed, under * 0.75);
	// Wind ripples: long crests that bend a little and only grow in drifts.
	vec2 d = normalize(wind);
	float warp = (fbm(p * 0.11 + 2.0) - 0.5) * 5.0;
	float freq = 2.4;
	float phase = dot(p, d) * freq + warp;
	float drift = smoothstep(0.38, 0.7, fbm(p * 0.05 + 21.0));
	float ripple_k = (0.35 + 0.65 * drift) * (1.0 - faded) * (1.0 - wet_k);
	col *= 1.0 + sin(phase) * 0.05 * ripple_k;
	// Fine ripples close to the camera, a little finer than the long ones and cut across them.
	vec2 d2 = vec2(-d.y, d.x) * 0.8 + d * 0.6;
	float warp2 = (vnoise(p * 0.45) - 0.5) * 3.0;
	float phase2 = dot(p, d2) * 11.0 + warp2 * 2.5;
	float near_k = (1.0 - smoothstep(8.0, 30.0, -VERTEX.z)) * (0.3 + 0.7 * smoothstep(0.3, 0.6, fbm(p * 0.09 + 4.0))) * (1.0 - wet_k);
	col *= 1.0 + sin(phase2) * 0.055 * near_k;
	vec3 n_world = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec2 slope = d * cos(phase) * freq * 0.05 * ripple_k;
	slope += d2 * cos(phase2) * 11.0 * 0.007 * near_k;
	slope += vec2(vnoise(p * 30.0 + 3.0) - 0.5, vnoise(p * 30.0 + 8.0) - 0.5) * 0.05 * (1.0 - faded) * (1.0 - wet_k);
	n_world = normalize(n_world + vec3(-slope.x, 0.0, -slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_world, 0.0)).xyz);
	ALBEDO = col;
	ROUGHNESS = mix(0.9, 0.3, wet_k);
	SPECULAR = mix(0.22, 0.5, wet_k);
}
