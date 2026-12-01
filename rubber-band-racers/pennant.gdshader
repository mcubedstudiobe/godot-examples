shader_type spatial;
render_mode cull_disabled;
// A bunting pennant or a small flag: it flutters a little in the breeze, more toward its free tip. Its colour is the
// material's `base` times the instance (multimesh) colour, so a whole line of bunting shares one material.

uniform vec3 base : source_color = vec3(1.0);

varying vec3 tint;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float amount = clamp(length(VERTEX.xy) * 1.6, 0.0, 1.0);
	VERTEX.z += sin(TIME * 4.0 + w.x * 1.3 + w.z * 1.1) * 0.06 * amount;
	tint = COLOR.rgb * base;
}

void fragment() {
	ALBEDO = tint;
	ROUGHNESS = 0.7;
	SPECULAR = 0.2;
	BACKLIGHT = tint * 0.3;
}
