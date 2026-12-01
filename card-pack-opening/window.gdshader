shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
#include "res://noise.gdshaderinc"
// A rainy night window: a dark blue sky, a soft glow of far-off lights as round bokeh, and streaks of rain running
// down the glass. Everything is a function of UV and TIME, so it is the same every take.

uniform float rain_speed = 0.5;

float cell_hash(vec2 c) { return hash21(c); }

void fragment() {
	vec2 uv = UV;
	vec3 sky = mix(vec3(0.03, 0.05, 0.16), vec3(0.1, 0.1, 0.26), smoothstep(0.0, 1.0, uv.y));
	vec3 col = sky;
	// the city: warm and cool dots, big enough to blur into bokeh
	for (int layer = 0; layer < 3; layer++) {
		float scale = 7.0 + float(layer) * 6.0;
		vec2 g = uv * vec2(scale * 1.6, scale);
		vec2 id = floor(g);
		vec2 f = fract(g) - 0.5;
		float h = cell_hash(id + float(layer) * 11.0);
		vec2 off = (vec2(cell_hash(id + 3.1), cell_hash(id + 7.7)) - 0.5) * 0.5;
		float r = 0.12 + 0.12 * h;
		float disc = smoothstep(r, r * 0.55, length(f - off));
		float on = step(0.55, h) * smoothstep(0.62, 0.0, uv.y);
		vec3 lc = mix(vec3(1.0, 0.7, 0.35), vec3(0.4, 0.7, 1.0), step(0.78, cell_hash(id + 5.5)));
		lc = mix(lc, vec3(1.0, 0.4, 0.6), step(0.9, cell_hash(id + 9.3)));
		col += lc * disc * on * (0.32 - 0.07 * float(layer));
	}
	// rain: thin streaks sliding down
	float streaks = 0.0;
	for (int k = 0; k < 2; k++) {
		float cols = 38.0 + float(k) * 23.0;
		float cx = floor(uv.x * cols);
		float hx = cell_hash(vec2(cx, float(k) * 4.0));
		float speed = rain_speed * (0.5 + hx);
		float y = fract(uv.y * 0.6 + TIME * speed * 0.35 + hx * 5.0);
		float width = 0.5 - abs(fract(uv.x * cols) - 0.5);
		float len = smoothstep(0.0, 0.5, y) * smoothstep(1.0, 0.5, y);
		streaks += smoothstep(0.1, 0.35, width) * pow(len, 5.0) * step(0.45, hx) * 0.5;
	}
	col += vec3(0.5, 0.65, 1.0) * streaks * 0.16;
	ALBEDO = col;
}
