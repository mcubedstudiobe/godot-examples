shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_always;
// The street seen through the shop window on a bright morning: a peach-to-blue sky with soft clouds, and a row of pastel
// buildings with lit windows, drawn once on a single backdrop so it costs nothing. The backdrop is far behind the glass and the
// camera's depth of field softens it further, so it reads as a place without competing with the machine.

uniform vec3 sky_low : source_color = vec3(1.0, 0.86, 0.7);
uniform vec3 sky_high : source_color = vec3(0.62, 0.8, 0.96);
uniform float brightness = 0.82;

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	vec3 col = mix(sky_low, sky_high, smoothstep(0.25, 0.95, uv.y));
	// Soft clouds.
	float cloud = smoothstep(0.55, 0.9, sin(uv.x * 11.0 + sin(uv.y * 9.0) * 1.5) * 0.5 + 0.5) * smoothstep(0.55, 0.8, uv.y) * 0.25;
	col = mix(col, vec3(1.0), cloud);
	// Two rows of buildings: far ones pale, near ones warmer and taller.
	for (int row = 0; row < 2; row++) {
		float scale = row == 0 ? 7.0 : 5.0;
		float cell = floor(uv.x * scale + float(row) * 3.0);
		float h = 0.28 + hash(cell + float(row) * 17.0) * (row == 0 ? 0.22 : 0.3);
		float local_x = fract(uv.x * scale + float(row) * 3.0);
		float roof = h + (row == 0 ? 0.0 : -0.06);
		if (uv.y < roof) {
			vec3 wall = row == 0 ? vec3(0.96, 0.78, 0.72) : vec3(0.98, 0.9, 0.78);
			float pick = hash(cell * 3.1 + float(row));
			if (pick < 0.33) wall = row == 0 ? vec3(0.78, 0.86, 0.92) : vec3(0.74, 0.9, 0.86);
			else if (pick < 0.66) wall = row == 0 ? vec3(0.98, 0.84, 0.6) : vec3(0.98, 0.72, 0.7);
			vec2 w = vec2(local_x * 4.0, uv.y * (row == 0 ? 26.0 : 20.0));
			vec2 wc = fract(w);
			float win = step(0.2, wc.x) * step(wc.x, 0.8) * step(0.25, wc.y) * step(wc.y, 0.78);
			vec3 glass = mix(vec3(0.55, 0.72, 0.88), vec3(1.0, 0.88, 0.58), step(0.6, hash(floor(w.x) + floor(w.y) * 7.0 + cell)));
			col = mix(wall * (row == 0 ? 1.0 : 0.96), glass, win * 0.9);
			// A rooftop line.
			col = mix(col, wall * 0.8, smoothstep(0.006, 0.0, roof - uv.y));
		}
	}
	// The street itself, a soft warm band at the bottom.
	col = mix(col, vec3(0.9, 0.78, 0.66), smoothstep(0.2, 0.0, uv.y));
	ALBEDO = col * brightness;
}
