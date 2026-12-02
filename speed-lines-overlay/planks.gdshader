shader_type spatial;
// Boardwalk planks, drawn from the world position so the deck is one big box and the planks never swim: boards run along z, each with its own tone, a dark gap
// between neighbours, a butt joint every few metres at its own spot, a little grain and a nail at each end.
uniform vec3 wood_a : source_color = vec3(0.62, 0.43, 0.27);
uniform vec3 wood_b : source_color = vec3(0.42, 0.28, 0.2);
uniform float board_width = 0.22;
uniform float board_length = 2.6;
varying vec3 world;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float col = floor(world.x / board_width);
	float u = fract(world.x / board_width);
	float shift = hash(vec2(col, 3.0)) * board_length;
	float row = floor((world.z + shift) / board_length);
	float v = fract((world.z + shift) / board_length);
	float tone = hash(vec2(col, row));
	vec3 c = mix(wood_a, wood_b, tone * 0.85);
	float grain = 0.5 + 0.5 * sin(world.x * 90.0 + sin(world.z * 7.0 + tone * 20.0) * 2.5 + tone * 40.0);
	c *= 0.9 + 0.12 * grain;
	float gap = smoothstep(0.05, 0.0, u) + smoothstep(0.95, 1.0, u);
	float joint = smoothstep(0.012, 0.0, v) + smoothstep(0.988, 1.0, v);
	c = mix(c, vec3(0.06, 0.04, 0.05), clamp(gap + joint, 0.0, 1.0));
	float nail = smoothstep(0.03, 0.02, length(vec2((u - 0.5) * board_width, (min(v, 1.0 - v)) * board_length - 0.08)));
	c = mix(c, vec3(0.18, 0.15, 0.15), nail);
	ALBEDO = c;
	ROUGHNESS = 0.62 + 0.25 * tone;
	SPECULAR = 0.35;
}
