shader_type canvas_item;
// The release wave: a soft ring of light and bent picture that grows from the caster until it has crossed every edge. It is
// a bell curve round `radius` (never a drawn line, never a quad), with a faint wake trailing behind it, and it bends the
// picture a little where it passes, like heat over a road. Distances are in screen heights; `aspect` is width over height.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec2 centre = vec2(0.4, 0.5);
uniform float aspect = 1.0;
uniform float radius = 0.0;
uniform float width = 0.09;
uniform float strength = 0.0;
uniform vec3 tint : source_color = vec3(1.0, 0.82, 0.6);
uniform float bend = 0.014;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 p = (uv - centre) * vec2(aspect, 1.0);
	float d = length(p);
	float x = (d - radius) / width;
	float band = exp(-x * x);
	// How much the ring pushes the picture outward: its slope, so it bulges ahead of the ring and pulls in behind it.
	float push = -2.0 * x * band;
	vec2 dir = p / max(d, 0.0001) / vec2(aspect, 1.0);
	vec3 scene = texture(screen_tex, uv - dir * push * bend * strength).rgb;
	float wake = smoothstep(radius - width * 5.0, radius, d) * step(d, radius) * 0.16;
	vec3 col = scene + tint * (band * 0.55 + wake) * strength;
	COLOR = vec4(col, 1.0);
}
