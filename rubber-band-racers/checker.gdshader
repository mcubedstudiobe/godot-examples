shader_type spatial;
render_mode cull_disabled;
// The chequered finish strip: black and white squares, `columns` across and `rows` along, with an anti-aliased edge. Drawn
// on a flat quad laid over the boardwalk; U runs across the track, V along it.

uniform float columns = 14.0;
uniform float rows = 2.0;
uniform vec3 light : source_color = vec3(0.97, 0.97, 0.94);
uniform vec3 dark : source_color = vec3(0.06, 0.06, 0.08);

void fragment() {
	vec2 g = UV * vec2(columns, rows);
	float s = sin(PI * g.x) * sin(PI * g.y);
	float w = fwidth(s) * 0.9 + 0.0015;
	float chk = smoothstep(-w, w, s);
	ALBEDO = mix(dark, light, chk);
	ROUGHNESS = 0.55;
	SPECULAR = 0.3;
}
