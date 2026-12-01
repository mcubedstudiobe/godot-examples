shader_type spatial;
// The boss's foam club: soft orange with cream bands along its length, a dull toy sheen and a light rim, so it
// reads as a prop from across the arena. The lathe puts the distance along the club in UV.y.

uniform vec3 base : source_color = vec3(0.96, 0.46, 0.14);
uniform vec3 band : source_color = vec3(0.98, 0.9, 0.7);

void fragment() {
	float stripe = smoothstep(0.46, 0.5, abs(fract(UV.y * 5.0) - 0.5));
	vec3 colour = mix(base, band, stripe * step(0.28, UV.y));
	ALBEDO = colour;
	ROUGHNESS = 0.78;
	SPECULAR = 0.3;
	RIM = 0.35;
	RIM_TINT = 0.6;
}
