shader_type spatial;
// The station wall: brushed, glossy dark panels in staggered rows with seams, rivets and a lit
// groove, and a round window cut out of it. The cutout is a discard, so the wall is one quad.

uniform vec2 window_centre = vec2(0.0, 1.35);
uniform float window_radius = 2.2;
uniform vec3 base_colour : source_color = vec3(0.115, 0.145, 0.22);
uniform vec3 trim_colour : source_color = vec3(1.0, 0.66, 0.32);
uniform vec2 panel = vec2(1.25, 0.95);

varying vec3 wpos;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x),
			mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xy;
	float r = length(p - window_centre);
	if (r < window_radius) {
		discard;
	}
	float row = floor(p.y / panel.y);
	vec2 q = vec2(p.x + mod(row, 2.0) * 0.5 * panel.x, p.y) / panel;
	vec2 f = fract(q);
	vec2 edge = min(f, 1.0 - f) * panel;
	float seam = min(edge.x, edge.y);
	float groove = 1.0 - smoothstep(0.004, 0.022, seam);
	float bevel = smoothstep(0.0, 0.07, seam);
	vec2 id = floor(q) + vec2(row * 7.0, 0.0);
	float tone = 0.88 + 0.24 * hash12(id);
	float brush = vnoise(vec2(p.x * 2.0, p.y * 90.0)) * 0.5 + vnoise(vec2(p.x * 9.0, p.y * 14.0)) * 0.5;
	// Rivets in the corners of every panel.
	float rivet = 1.0 - smoothstep(0.011, 0.017, length(edge - vec2(0.075)));
	vec3 col = base_colour * tone * (0.78 + 0.34 * bevel) * (0.9 + 0.2 * brush);
	// Darker toward the window, as if the wall is thick there.
	float depth_shade = smoothstep(window_radius, window_radius + 0.55, r);
	col *= mix(0.45, 1.0, depth_shade);
	col = mix(col, col * 0.35, groove);
	col = mix(col, vec3(0.62, 0.68, 0.8), rivet * 0.8);
	ALBEDO = col;
	METALLIC = 0.65;
	ROUGHNESS = clamp(0.30 + 0.22 * brush + 0.2 * groove, 0.0, 1.0);
	SPECULAR = 0.7;
	// A thin warm light strip along a groove every few rows, and a glowing ring round the window.
	float strip_row = step(0.5, fract(row / 4.0 + 0.125)) * 0.0;
	float ring = smoothstep(0.035, 0.0, abs(r - (window_radius + 0.42)));
	float lamp_line = (1.0 - smoothstep(0.0, 0.012, abs(p.y - 0.30))) * step(abs(p.x), 6.5);
	EMISSION = trim_colour * (ring * 1.0 + lamp_line * 0.5 + strip_row);
}
