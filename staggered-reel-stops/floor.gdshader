shader_type spatial;
// The shop floor: cream and teal tiles with a thin grout line and a polished sheen, so the lamps leave soft highlights on it.

uniform vec3 tile_a : source_color = vec3(1.0, 0.93, 0.8);
uniform vec3 tile_b : source_color = vec3(0.6, 0.84, 0.78);
uniform float tile = 0.34;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 g = world.xz / tile;
	vec2 f = fract(g);
	float check = mod(floor(g.x) + floor(g.y), 2.0);
	vec3 c = mix(tile_a, tile_b, check);
	float line = smoothstep(0.018, 0.006, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
	c = mix(c, vec3(0.55, 0.42, 0.34), line * 0.7);
	ALBEDO = c;
	ROUGHNESS = mix(0.5, 0.7, line);
	SPECULAR = 0.3;
}
