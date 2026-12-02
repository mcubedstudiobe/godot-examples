shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// The machine's window glass: almost clear, so the wheels read plainly. Two soft diagonal reflections lie across it and a very
// faint tint at the edge says it is glass. Nothing here adds more than a little light, so no symbol is washed out.

uniform float shine = 0.16;
uniform vec3 tint : source_color = vec3(1.0, 0.95, 0.86);

varying vec2 pane;

void vertex() {
	pane = UV;
}

void fragment() {
	vec2 q = pane - 0.5;
	float diag = q.x * 0.9 + q.y * 0.55;
	float wide = smoothstep(0.075, 0.0, abs(diag + 0.16)) ;
	float thin = smoothstep(0.022, 0.0, abs(diag - 0.07));
	float edge = smoothstep(0.42, 0.5, max(abs(q.x), abs(q.y)));
	ALBEDO = tint;
	ALPHA = clamp((wide * 0.55 + thin * 0.4) * shine * 2.0 + edge * 0.08, 0.0, 0.3);
}
