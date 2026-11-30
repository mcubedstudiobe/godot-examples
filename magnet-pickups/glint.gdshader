shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, fog_disabled;
// A four-point sparkle that always faces the camera and flashes now and then.

uniform vec3 tint : source_color = vec3(1.0, 0.9, 0.6);
uniform float phase = 0.0;
uniform float rate = 0.8;
uniform float size = 1.0;

varying float flash;

void vertex() {
	float t = fract(TIME * rate + phase);
	flash = pow(sin(t * 3.14159265), 6.0);
	// Face the camera: keep the quad's position, drop its rotation.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX *= size * (0.2 + 0.8 * flash);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float arms = 0.045 / (abs(p.x * p.y) * 6.0 + 0.045);
	float fade = smoothstep(1.0, 0.0, length(p));
	float core = smoothstep(0.3, 0.0, length(p));
	ALBEDO = tint;
	ALPHA = clamp((arms * fade + core) * flash, 0.0, 1.0);
}
