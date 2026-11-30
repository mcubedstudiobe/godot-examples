shader_type spatial;
// The bandana: red cloth with white polka dots and a faint weave.

uniform vec4 cloth : source_color = vec4(0.78, 0.1, 0.1, 1.0);
uniform vec4 dot_colour : source_color = vec4(1.0, 0.95, 0.85, 1.0);
uniform float dots = 8.0;

varying vec3 opos;

void vertex() {
	opos = VERTEX;
}

void fragment() {
	vec3 p = opos * dots;
	vec3 cell = fract(p) - 0.5;
	// A 3D lattice of small spheres crossing the surface reads as a polka dot print.
	float d = length(cell + vec3(0.0, 0.0, 0.0));
	vec3 id = floor(p);
	float offset = mod(id.x + id.y + id.z, 2.0);
	float spot = smoothstep(0.34, 0.28, d) * offset;
	float weave = 0.5 + 0.5 * sin(opos.x * 380.0) * sin(opos.z * 380.0 + opos.y * 200.0);
	vec3 col = mix(cloth.rgb, dot_colour.rgb, spot);
	ALBEDO = col * (0.88 + 0.12 * weave);
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
	RIM = 0.5;
	RIM_TINT = 0.6;
}
