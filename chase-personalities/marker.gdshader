shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
// A soft round marker on the ground: a dark rim, a coloured ring and a pale centre. UV is the quad's own plane, 0 to 1.

uniform vec4 colour : source_color = vec4(1.0, 0.2, 0.2, 1.0);

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float outer = 1.0 - smoothstep(0.9, 1.0, r);
	float ring = smoothstep(0.5, 0.58, r) * (1.0 - smoothstep(0.78, 0.86, r));
	float centre = 1.0 - smoothstep(0.0, 0.3, r);
	float shape = clamp(ring + centre, 0.0, 1.0);
	vec3 lit = mix(colour.rgb, vec3(1.0), centre);
	ALBEDO = mix(vec3(0.05, 0.03, 0.06), lit, shape);
	ALPHA = colour.a * outer * clamp(shape + 0.45 * (1.0 - smoothstep(0.3, 0.5, abs(r - 0.68))) , 0.0, 1.0);
}
