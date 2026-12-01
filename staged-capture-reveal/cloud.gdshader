shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
#include "res://noise.gdshaderinc"
// A raincloud's soft grey fluff: pale on top, a slate blue-grey underneath, a little mottling and a pale rim so the edge never
// goes dark. The wrap lighting keeps the shaded side soft, so the face on it always reads.

uniform vec3 top_colour : source_color = vec3(0.8, 0.84, 0.92);
uniform vec3 under_colour : source_color = vec3(0.5, 0.56, 0.69);
uniform float lift = 0.0;

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec3 world_normal = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float up = world_normal.y * 0.5 + 0.5;
	float blotch = fbm(local.xy * 9.0 + local.z * 5.0);
	vec3 col = mix(under_colour, top_colour, smoothstep(0.1, 0.9, up));
	col *= 0.93 + 0.14 * blotch;
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.5);
	ALBEDO = col + vec3(lift);
	EMISSION = vec3(0.7, 0.78, 0.92) * rim * 0.12 + col * 0.06;
	ROUGHNESS = 1.0;
}
