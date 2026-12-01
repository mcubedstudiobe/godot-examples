shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
// A beam of spotlight haze. The mesh is an open cone, narrow end up, with UV.y 0 at the lamp and 1 at the floor. It is
// brightest at the lamp and its axis and fades toward the floor and the edges, so the beam never has a hard outline.

uniform vec3 tint : source_color = vec3(1.0, 0.8, 0.5);
uniform float strength = 0.16;

void fragment() {
	float along = 1.0 - UV.y;
	// Fade at the edge of the cone: the view ray grazes the cone there.
	float facing = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float soft = pow(facing, 1.6);
	ALBEDO = tint * strength * soft * (0.25 + 0.75 * pow(along, 0.8)) * smoothstep(0.0, 0.08, UV.y);
	ALPHA = 1.0;
}
