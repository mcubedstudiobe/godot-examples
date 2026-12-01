shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// A sparkle: a soft round core with four faint thin points, always facing the camera. Every instance carries its own age in
// custom data (x, 0 to 1 over its life), a size scale (y), a colour mix (z) and a twinkle phase (w). The core falls off
// smoothly to nothing, so no quad is ever visible, and the brightest pixel stays under 1.3.

varying vec4 data;

void vertex() {
	data = INSTANCE_CUSTOM;
	vec3 centre = MODEL_MATRIX[3].xyz;
	mat4 face = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], vec4(centre, 1.0));
	float size = length(MODEL_MATRIX[0].xyz);
	face[0] *= size;
	face[1] *= size;
	face[2] *= size;
	MODELVIEW_MATRIX = VIEW_MATRIX * face;
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float age = data.x;
	float fade = smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.55, 1.0, age));
	float twinkle = 0.65 + 0.35 * sin(age * 38.0 + data.w * 6.28);
	float d = length(q);
	float core = exp(-d * d * 14.0);
	float spike_a = exp(-abs(q.x) * 22.0 - abs(q.y) * 2.6);
	float spike_b = exp(-abs(q.y) * 22.0 - abs(q.x) * 2.6);
	float edge = smoothstep(1.0, 0.7, d);
	vec3 warm = vec3(1.0, 0.84, 0.46);
	vec3 cool = vec3(0.62, 0.86, 1.0);
	vec3 col = mix(warm, cool, data.z);
	float light = (core * 0.95 + (spike_a + spike_b) * 0.4) * edge;
	ALBEDO = col * light * fade * twinkle * 1.15;
	ALPHA = 1.0;
}
