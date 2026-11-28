shader_type spatial;
render_mode cull_disabled;
#include "res://noise.gdshaderinc"
// A gathered curtain: soft vertical folds in the shading and the normals, with a faint weave.
uniform vec3 fabric : source_color = vec3(0.78, 0.5, 0.18);
uniform float folds = 7.0;
varying vec3 opos;

void vertex() {
	opos = VERTEX;
	VERTEX.z += sin(VERTEX.x * folds * 3.1416) * 0.045 * smoothstep(-1.0, 1.0, VERTEX.y + 1.0);
}

void fragment() {
	float f = sin(opos.x * folds * 3.1416);
	float shade = 0.72 + 0.28 * (f * 0.5 + 0.5);
	float weave = vnoise(vec2(opos.x * 90.0, opos.y * 30.0));
	ALBEDO = fabric * shade * (0.92 + 0.12 * weave);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(cos(opos.x * folds * 3.1416) * 0.5, 0.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 0.9;
}
