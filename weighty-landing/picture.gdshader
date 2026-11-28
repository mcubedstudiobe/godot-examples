shader_type spatial;
#include "res://noise.gdshaderinc"
// A framed print on the wall: a night sky with a crescent moon and a few stars (kind 0), or a ringed
// planet (kind 1), or a glowing crescent nightlight (kind 2, which is lit from within).

uniform int kind = 0;
uniform vec3 paper : source_color = vec3(0.08, 0.14, 0.32);
varying vec2 uv_pic;

void vertex() {
	uv_pic = UV;
}

void fragment() {
	vec2 p = (uv_pic - 0.5) * vec2(1.0, 1.0);
	vec3 col = paper * (0.8 + 0.4 * (1.0 - uv_pic.y));
	float shape = 0.0;
	vec3 tint = vec3(0.98, 0.9, 0.55);
	if (kind == 0 || kind == 2) {
		float moon = max(length(p - vec2(-0.02, 0.0)) - 0.32, -(length(p - vec2(0.12, 0.06)) - 0.28));
		shape = smoothstep(0.01, -0.01, moon);
	} else {
		float planet = length(p) - 0.22;
		vec2 q = vec2(p.x * 0.97 - p.y * 0.25, p.y * 0.97 + p.x * 0.25);
		float ring = abs(length(q * vec2(1.0, 2.6)) - 0.44) - 0.03;
		shape = max(smoothstep(0.01, -0.01, planet), smoothstep(0.01, -0.01, ring) * step(0.0, -q.y + 0.1 * sign(q.x) * 0.0 + (planet < 0.0 ? 1.0 : 0.0)));
		shape = max(shape, smoothstep(0.012, -0.012, ring) * step(0.02, q.y + (planet < 0.0 ? -1.0 : 0.0) + 0.0));
		tint = vec3(0.95, 0.6, 0.35);
	}
	vec2 cell = floor(uv_pic * 9.0);
	vec2 local = fract(uv_pic * 9.0) - 0.5;
	float h = hash21(cell);
	float star = smoothstep(0.1, 0.0, length(local - (vec2(hash21(cell + 4.0), hash21(cell + 8.0)) - 0.5) * 0.5)) * step(0.7, h);
	col += vec3(0.9, 0.9, 0.8) * star * 0.7;
	col = mix(col, tint, shape);
	ALBEDO = col;
	ROUGHNESS = 0.7;
	if (kind == 2) {
		float body = shape;
		ALBEDO = mix(vec3(0.0), tint, body);
		EMISSION = tint * body * 0.9;
		ALPHA = body;
	}
}
