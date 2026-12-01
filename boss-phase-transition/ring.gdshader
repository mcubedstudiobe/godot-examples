shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// The shockwave: a soft band of light that runs out along the floor from a point. It is drawn on a flat quad far
// bigger than the ring, and the band fades to nothing well inside the quad's edge, so no square is ever visible.
// `radius` is where the band is, in metres, `width` how thick it is, and `fade` its overall strength.

uniform float radius = 0.5;
uniform float width = 0.35;
uniform float fade = 1.0;
uniform float half_size = 6.0;
uniform int bands = 1;
uniform vec3 colour : source_color = vec3(1.0, 0.62, 0.28);

varying vec2 plane;

void vertex() {
	plane = VERTEX.xz;
}

void fragment() {
	float d = length(plane);
	float edge = smoothstep(radius - width, radius, d) * (1.0 - smoothstep(radius, radius + width * 1.6, d));
	float trailing = smoothstep(radius - width * 3.0, radius - width, d) * (1.0 - smoothstep(radius - width, radius, d)) * 0.25;
	// A second, thinner band trails the first by a fixed gap: the jump slam lands a double ring.
	if (bands > 1) {
		float second_radius = radius - 1.3;
		float second = smoothstep(second_radius - width * 0.6, second_radius, d) * (1.0 - smoothstep(second_radius, second_radius + width, d));
		edge += second * 0.85 * step(0.0, second_radius);
	}
	float soft = 1.0 - smoothstep(half_size * 0.7, half_size * 0.98, d);
	float strength = (edge + trailing) * soft * fade;
	ALBEDO = colour * strength * 1.6;
	ALPHA = 1.0;
}
