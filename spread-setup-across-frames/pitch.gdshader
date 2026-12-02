shader_type spatial;
// The pitch: mown stripes and chalk lines, painted from the world position so the lines stay put. Dusk makes it dark, and the floodlights light it.

uniform vec3 grass_a : source_color = vec3(0.12, 0.42, 0.2);
uniform vec3 grass_b : source_color = vec3(0.16, 0.5, 0.25);
uniform vec3 chalk : source_color = vec3(0.92, 0.95, 0.9);
uniform float stripe = 2.4;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float band = step(0.5, fract(world.z / (stripe * 2.0)));
	vec3 grass = mix(grass_a, grass_b, band);
	float fibre = 0.94 + 0.06 * sin(world.x * 38.0) * sin(world.z * 31.0);
	// The touchline, the halfway line and the centre circle.
	float touch = 1.0 - smoothstep(0.04, 0.08, abs(world.z + 5.2));
	float half_line = 1.0 - smoothstep(0.04, 0.08, abs(world.x));
	float circle = 1.0 - smoothstep(0.04, 0.08, abs(length(world.xz - vec2(0.0, 7.0)) - 3.2));
	float line = max(touch, max(half_line * step(world.z, 14.0), circle));
	ALBEDO = mix(grass * fibre, chalk, line * 0.85);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
