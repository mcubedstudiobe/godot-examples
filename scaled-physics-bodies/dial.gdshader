shader_type spatial;
render_mode unshaded;
// The weighing scale's dial face: a cream disc with a ring of ticks (a longer one every fifth), a red zone at the top of the sweep and a dark hub.
// It is drawn in the disc's own UV, so it faces whichever way the disc does.

uniform float sweep = 4.7; // radians of the dial's travel, clockwise from the lower left

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	vec3 col = vec3(0.98, 0.95, 0.86);
	col *= 1.0 - 0.1 * smoothstep(0.55, 1.0, r);
	float a = atan(p.x, -p.y); // 0 at the top, clockwise
	float t = mod(a + sweep * 0.5, 6.28318) / sweep;
	if (t <= 1.0) {
		float ticks = abs(fract(t * 40.0 + 0.5) - 0.5) * sweep * r / 40.0;
		float big = abs(fract(t * 8.0 + 0.5) - 0.5) * sweep * r / 8.0;
		float tick = smoothstep(0.012, 0.004, ticks) * smoothstep(0.62, 0.7, r) * smoothstep(0.93, 0.9, r);
		float long_tick = smoothstep(0.02, 0.008, big) * smoothstep(0.5, 0.56, r) * smoothstep(0.93, 0.9, r);
		col = mix(col, vec3(0.1, 0.1, 0.12), max(tick, long_tick));
		float zone = smoothstep(0.78, 0.8, t) * smoothstep(0.94, 0.9, r) * smoothstep(0.78, 0.82, r);
		col = mix(col, vec3(0.86, 0.14, 0.12), zone * 0.9);
	}
	col = mix(col, vec3(0.14, 0.14, 0.17), smoothstep(0.1, 0.08, r));
	col = mix(col, vec3(0.2, 0.2, 0.22), smoothstep(0.97, 0.99, r));
	ALBEDO = col;
}
