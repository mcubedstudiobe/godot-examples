shader_type canvas_item;
render_mode blend_add;
// The release pulse: a warm light added over the whole picture. It is brightest toward the edges and held back round the
// caster (at `centre`), so the caster stays readable inside it. `strength` ramps up over several frames and falls away.

uniform float strength = 0.0;
uniform vec2 centre = vec2(0.4, 0.5);
uniform float aspect = 1.0;
uniform vec3 colour : source_color = vec3(1.0, 0.8, 0.55);
uniform float centre_share = 0.55;

void fragment() {
	vec2 p = (UV - centre) * vec2(aspect, 1.0);
	float edge = smoothstep(0.08, 0.7, length(p));
	COLOR = vec4(colour * strength * mix(centre_share, 1.0, edge), 1.0);
}
