shader_type spatial;
// A wooden water tank on a rooftop: vertical staves with dark gaps, weathered by tone, and flat iron hoops round it. Uses the cylinder's own UV:
// u runs round the tank and v runs up it.

uniform vec3 wood : source_color = vec3(0.34, 0.2, 0.11);
uniform vec3 wood_dark : source_color = vec3(0.17, 0.1, 0.06);
uniform vec3 iron : source_color = vec3(0.07, 0.075, 0.09);
uniform float staves = 28.0;
uniform float hoops = 5.0;
uniform float height_m = 2.4;
uniform float seed = 0.0;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void fragment() {
	float s = UV.x * staves;
	float id = floor(s);
	float f = fract(s);
	float gap = smoothstep(0.0, 0.07, f) * smoothstep(1.0, 0.93, f);
	float tone = hash11(id + seed * 13.0);
	float grain = 0.5 + 0.5 * sin(UV.y * height_m * 38.0 + tone * 20.0);
	vec3 col = mix(wood_dark, wood, 0.55 + 0.45 * tone) * (0.85 + 0.15 * grain);
	col = mix(wood_dark * 0.4, col, gap);
	// Iron hoops, evenly spaced up the tank.
	float h = UV.y * hoops;
	float hoop = smoothstep(0.05, 0.03, abs(fract(h) - 0.5));
	float rivet = smoothstep(0.05, 0.03, abs(fract(h) - 0.5)) * smoothstep(0.6, 0.0, abs(fract(s * 0.5) - 0.5) * 4.0 - 0.5);
	col = mix(col, iron, hoop);
	ALBEDO = col;
	ROUGHNESS = mix(0.85, 0.5, hoop);
	METALLIC = hoop * 0.5;
}
