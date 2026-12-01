shader_type spatial;
// The rooftop's wooden deck: planks along X in a handful of warm tones with a dark gap between them, a staggered
// end joint on each plank and a fine grain.

uniform vec3 wood_a : source_color = vec3(0.62, 0.42, 0.28);
uniform vec3 wood_b : source_color = vec3(0.48, 0.3, 0.2);
uniform float plank = 0.22;

varying vec3 wpos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float row = floor(wpos.z / plank);
	float along = wpos.x + hash(vec2(row, 3.0)) * 2.0;
	float board = floor(along / 1.6);
	float tone = hash(vec2(row, board));
	vec2 f = vec2(fract(along / 1.6) * 1.6, fract(wpos.z / plank) * plank);
	float gap = 1.0 - smoothstep(0.0, 0.006, f.y) * smoothstep(0.0, 0.006, plank - f.y) * smoothstep(0.0, 0.006, f.x) * smoothstep(0.0, 0.006, 1.6 - f.x);
	float grain = 0.5 + 0.5 * sin((wpos.z + tone * 3.0) * 140.0 + sin(wpos.x * 9.0 + tone * 20.0) * 2.0);
	vec3 col = mix(wood_a, wood_b, tone) * (0.9 + 0.1 * grain);
	ALBEDO = mix(col, vec3(0.04, 0.03, 0.035), gap);
	ROUGHNESS = mix(0.55, 0.8, tone);
	SPECULAR = 0.45;
}
