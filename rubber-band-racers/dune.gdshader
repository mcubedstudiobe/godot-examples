shader_type spatial;
render_mode cull_back;
// Far dunes and headlands: sand low down, a soft sage-green cover of dune grass on the crests, from the world height. Plain
// and smooth; the haze does the rest at this distance.

uniform vec3 sand : source_color = vec3(0.84, 0.70, 0.46);
uniform vec3 grass : source_color = vec3(0.22, 0.46, 0.22);
uniform float grass_from = 1.5;
uniform float grass_span = 6.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float k = smoothstep(grass_from, grass_from + grass_span, wpos.y);
	ALBEDO = mix(sand, grass, k);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
