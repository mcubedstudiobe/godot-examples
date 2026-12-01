shader_type spatial;
// The coil. The mesh is built at its rest height. Each vertex carries the height of its own piece of wire in COLOR.r (0 at
// the bottom of the coil, 1 at the top), and the vertex stage moves it with `squeeze`, so a squeezed coil gets closer turns
// and keeps a round wire.

uniform float squeeze = 1.0; // 1 at rest, below 1 squeezed, above 1 stretched
uniform float rest_height = 0.46;
uniform vec3 steel : source_color = vec3(0.5, 0.54, 0.62);

void vertex() {
	VERTEX.y += (squeeze - 1.0) * COLOR.r * rest_height;
}

void fragment() {
	ALBEDO = steel;
	METALLIC = 0.85;
	ROUGHNESS = 0.28;
	SPECULAR = 0.6;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	EMISSION = vec3(1.0, 0.82, 0.6) * rim * 0.18;
}
