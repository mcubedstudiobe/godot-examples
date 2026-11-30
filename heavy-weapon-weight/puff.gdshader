shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// A soft round puff that always faces the camera, for snow powder and breath. The bottom of the
// puff is a little bluer than the top, so a ring of them reads as lumps of powder, not flat discs.

uniform sampler2D tex : source_color;
uniform vec4 tint : source_color = vec4(0.96, 0.98, 1.0, 1.0);
uniform float alpha = 1.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
			vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
			vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
			vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec4 t = texture(tex, UV);
	vec3 shade = mix(vec3(0.66, 0.74, 0.92), tint.rgb, smoothstep(1.0, 0.25, UV.y));
	ALBEDO = shade;
	ALPHA = t.a * alpha * COLOR.a;
}
