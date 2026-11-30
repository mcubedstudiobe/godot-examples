shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_back, fog_disabled, shadows_disabled;
// The hurtbox, drawn as a thin glowing shell: bright edges, a few rings around it, and a slow shimmer.
// `power` is 1 while the hurtbox is live and 0 while it is switched off; the demo drives it from the
// hurtbox's own `monitorable` flag, so what you see is what the dart's `Area3D` can hit.

uniform float power = 1.0;
uniform vec3 colour : source_color = vec3(1.0, 0.32, 0.22);
uniform vec3 core_colour : source_color = vec3(1.0, 0.85, 0.55);

varying float height;

void vertex() {
	height = VERTEX.y;
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	float rings = smoothstep(0.93, 1.0, abs(sin((height + TIME * 0.15) * 14.0)));
	float shimmer = 0.85 + 0.15 * sin(TIME * 5.0 + height * 6.0);
	float edge = clamp(rim * 1.6, 0.0, 1.0);
	ALBEDO = mix(colour, core_colour, rim * rim) * 1.6;
	ALPHA = clamp((edge * 0.9 + rings * 0.16 + 0.012) * shimmer, 0.0, 1.0) * power;
}
