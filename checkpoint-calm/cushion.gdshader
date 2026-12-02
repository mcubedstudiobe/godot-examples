shader_type spatial;
// A padded cushion: soft cloth with a quilted weave and a stitched seam, for the hammer's head and the piston's foot. Worked out in the
// mesh's own space, so it stays on the pad as it swings.

uniform vec3 cloth : source_color = vec3(1.0, 0.35, 0.37);
uniform vec3 stitch : source_color = vec3(1.0, 0.92, 0.75);

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float weave = 0.5 + 0.5 * sin(local.x * 140.0) * sin(local.y * 140.0 + local.z * 90.0);
	vec3 col = cloth * (0.9 + 0.1 * weave);
	// A seam round the middle with short stitches across it.
	float seam = smoothstep(0.012, 0.004, abs(local.y));
	float dash = step(0.5, fract(atan(local.z, local.x) * 5.0));
	col = mix(col, stitch, seam * dash * 0.9);
	ALBEDO = col;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
	RIM = 0.3;
	RIM_TINT = 0.7;
}
