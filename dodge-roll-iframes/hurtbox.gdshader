shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_back, fog_disabled, shadows_disabled;
// The hurtbox, drawn as a thin glowing edge and nothing else: only the silhouette of the shell is lit, so the
// face inside stays clear. `power` is 1 while the hurtbox is live and 0 while it is switched off; the demo
// drives it from the hurtbox's own `monitorable` flag, so what you see is what the dart's `Area3D` can hit.

uniform float power = 1.0;
uniform vec3 colour : source_color = vec3(1.0, 0.36, 0.24);
uniform vec3 core_colour : source_color = vec3(1.0, 0.85, 0.55);
// Where the edge starts and ends, as 1 - dot(normal, view): higher is closer to the silhouette.
uniform float edge_start = 0.78;
uniform float edge_end = 0.96;

void fragment() {
	float rim = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float edge = smoothstep(edge_start, edge_end, rim);
	ALBEDO = mix(colour, core_colour, edge * edge) * 1.5;
	ALPHA = edge * 0.95 * power;
}
