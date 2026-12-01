shader_type canvas_item;
// The shockwave: a thin circle of light that expands from a point and fades. It is drawn as a soft band round
// `radius` (a bell curve, so no hard edge), over a rect that covers the whole screen, so no quad is ever seen.
// All sizes are in UI pixels. `alpha` fades it out as it grows.

uniform vec2 rect_size = vec2(480.0, 270.0);
uniform vec2 centre = vec2(240.0, 40.0);
uniform float radius = 0.0;
uniform float thickness = 10.0;
uniform float alpha = 0.0;
uniform vec3 colour : source_color = vec3(1.0, 0.78, 0.3);

void fragment() {
	vec2 p = UV * rect_size - centre;
	float d = length(p);
	float off = (d - radius) / thickness;
	float band = exp(-off * off);
	// A faint glow trailing inside the ring, so the light reads as a wave and not a drawn line.
	float wake = (1.0 - smoothstep(radius - thickness * 4.0, radius, d)) * step(d, radius) * 0.18;
	// A tint laid over the picture (not added to it), so it shows on a bright sky and never pushes anything to white.
	COLOR = vec4(colour, clamp((band + wake) * alpha, 0.0, 1.0));
}
