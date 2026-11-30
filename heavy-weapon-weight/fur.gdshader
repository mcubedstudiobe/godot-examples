shader_type spatial;
// A fluffy bobble: grainy wool with a bright rim, so it reads as soft at any size.

uniform vec4 fluff : source_color = vec4(1.0, 0.97, 0.9, 1.0);

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

varying vec3 object_pos;

void vertex() {
	object_pos = VERTEX;
}

void fragment() {
	float grain = hash(floor(object_pos * 90.0));
	ALBEDO = fluff.rgb * (0.78 + 0.3 * grain);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	RIM = 1.0;
	RIM_TINT = 0.8;
}
