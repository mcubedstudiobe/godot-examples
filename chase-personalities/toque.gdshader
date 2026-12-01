shader_type spatial;
// A chef's hat: cloth in the baker's colour, pleated up the crown. UV.x runs round the hat and UV.y up it (hat.gd's lathe).

uniform vec3 tint : source_color = vec3(0.9, 0.2, 0.2);
uniform vec3 rim_colour : source_color = vec3(1.0, 0.9, 0.7);

void fragment() {
	float pleat = 0.5 + 0.5 * cos(UV.x * 6.28318 * 16.0);
	float crown = smoothstep(0.2, 0.42, UV.y);
	float band = 1.0 - smoothstep(0.17, 0.2, UV.y);
	vec3 c = tint * (1.0 - 0.22 * pleat * crown) * mix(1.0, 0.82, band);
	ALBEDO = c;
	ROUGHNESS = 0.82;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	EMISSION = c * 0.12 + rim_colour * rim * 0.22;
}
