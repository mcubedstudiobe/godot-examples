// Integer hashes for the mine's shaders: a number between 0 and 1 for a cell of a grid, with no visible pattern from cell to cell.
// (PCG, by Mark Jones and Melissa O'Neill's permuted congruential generator family.)

uint pcg(uint v) {
	uint state = v * 747796405u + 2891336453u;
	uint word = ((state >> ((state >> 28u) + 4u)) ^ state) * 277803737u;
	return (word >> 22u) ^ word;
}

float hash2(vec2 c) {
	uvec2 v = uvec2(ivec2(floor(c)) + ivec2(65536));
	return float(pcg(v.x + pcg(v.y))) * (1.0 / 4294967295.0);
}

float hash3(vec3 c) {
	uvec3 v = uvec3(ivec3(floor(c)) + ivec3(65536));
	return float(pcg(v.x + pcg(v.y + pcg(v.z)))) * (1.0 / 4294967295.0);
}

vec3 hash33(vec3 c) {
	uvec3 v = uvec3(ivec3(floor(c)) + ivec3(65536));
	uint h = pcg(v.x + pcg(v.y + pcg(v.z)));
	uint h2 = pcg(h);
	uint h3 = pcg(h2);
	return vec3(float(h), float(h2), float(h3)) * (1.0 / 4294967295.0);
}
