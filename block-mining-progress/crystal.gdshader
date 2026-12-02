shader_type spatial;
// A glowing crystal: dark and glassy at the base, brighter towards the tip, with a bright edge where the surface turns away from
// the eye. It lights nothing itself; the cool lights set among the clusters do that.

uniform vec3 tint : source_color = vec3(0.3, 0.8, 1.0);
uniform float energy = 1.4;

varying float height;

void vertex() {
	height = VERTEX.y;
}

void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float up = smoothstep(0.0, 0.9, height * 3.0);
	ALBEDO = tint * 0.18;
	ROUGHNESS = 0.12;
	SPECULAR = 0.9;
	EMISSION = tint * energy * (0.25 + 0.55 * up + 0.7 * edge);
}
