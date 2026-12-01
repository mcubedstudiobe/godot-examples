shader_type spatial;
render_mode cull_disabled;
// A foil pack: a puffy pillow with crimped ends and a gold spark on a violet-teal foil. The pack is made of two
// halves cut along a jagged tear line (`half` is -1 for the left half, +1 for the right). Light leaks out along the
// tear line and the pack's edge as `leak` grows, and the inside of an opened half glows.

uniform float half_side = -1.0;
uniform float leak = 0.0;
uniform float inside_glow = 0.0;
uniform float dissolve = 0.0; // 0 whole, 1 gone: a half breaks up into dots
uniform vec2 pack_size = vec2(0.46, 0.64);
uniform vec3 leak_colour : source_color = vec3(1.0, 0.82, 0.45);

varying vec2 pack_uv;

float zig(float v) {
	// the tear line: x of the split in 0..1, a triangle wave of v
	float w = abs(fract(v * 6.0) - 0.5) * 2.0;
	return 0.5 + (w - 0.5) * 0.07;
}

float rr(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float spark_shape(vec2 p) {
	float a = min(abs(p.x) * 6.0 + abs(p.y) * 1.7, abs(p.y) * 6.0 + abs(p.x) * 1.7);
	return (a - 0.62) * 0.12;
}

void vertex() {
	pack_uv = UV;
}

void fragment() {
	vec2 p = (pack_uv - vec2(0.5)) * pack_size * vec2(1.0, -1.0);
	float px = length(fwidth(p)) * 0.8;
	float d_edge = rr(p, pack_size * 0.5, 0.045);
	float tear = (pack_uv.x - zig(pack_uv.y)) * pack_size.x * half_side * -1.0;
	// keep this half's side of the tear
	float keep = tear;
	float alpha = min(smoothstep(px, -px, d_edge), smoothstep(-px, px, -keep + 0.0 * px));
	if (alpha < 0.5) {
		discard;
	}
	if (dissolve > 0.0 && fract(sin(dot(floor(pack_uv * 90.0), vec2(12.9898, 78.233))) * 43758.5453) < dissolve) {
		discard;
	}
	// the torn edge's distance, for its bright lip
	float tear_d = abs(tear);
	float edge_in = -d_edge;
	if (!FRONT_FACING) {
		// the inside of the pack: light
		ALBEDO = vec3(0.0);
		EMISSION = leak_colour * (0.35 + inside_glow * 0.9) * (0.7 + 0.3 * smoothstep(0.0, 0.12, edge_in));
		ROUGHNESS = 1.0;
	} else {
		float v = pack_uv.y;
		// foil: violet at the top to teal at the bottom, with a soft diagonal sheen
		vec3 foil = mix(vec3(0.22, 0.06, 0.5), vec3(0.02, 0.32, 0.48), smoothstep(0.0, 1.0, v));
		float sheen = smoothstep(0.0, 1.0, 0.5 + 0.5 * sin((pack_uv.x * 1.2 + pack_uv.y * 0.7) * 5.0));
		foil += vec3(0.1, 0.06, 0.14) * sheen;
		vec3 col = foil;
		// a gold band across the pack
		float band = abs(p.y + 0.02) - 0.07;
		col = mix(col, vec3(0.95, 0.62, 0.12), smoothstep(px, -px, band));
		col = mix(col, vec3(0.38, 0.18, 0.1), smoothstep(px, -px, abs(band + 0.012) - 0.003) * 0.0);
		// a big badge: a deep circle with a gold spark
		float badge = length(p - vec2(0.0, 0.1)) - 0.14;
		col = mix(col, vec3(0.1, 0.07, 0.3), smoothstep(px, -px, badge));
		col = mix(col, vec3(1.0, 0.83, 0.4), smoothstep(px, -px, abs(badge + 0.006) - 0.006));
		float s = spark_shape((p - vec2(0.0, 0.1)) * 1.05);
		col = mix(col, vec3(1.0, 0.9, 0.55), smoothstep(px, -px, s));
		// little diamonds along the lower half
		vec2 g = (p - vec2(0.0, -0.3)) * 18.0;
		vec2 f = abs(fract(g) - 0.5);
		float dia = smoothstep(0.2, 0.15, f.x + f.y) * smoothstep(0.0, 0.14, -p.y - 0.18) * 0.28;
		col = mix(col, vec3(1.0, 0.85, 0.5), dia);
		// crimped ends: silver, with ridges
		float crimp = smoothstep(0.268, 0.28, abs(p.y));
		float ridges = 0.5 + 0.5 * sin(p.x * 150.0);
		col = mix(col, mix(vec3(0.62, 0.66, 0.78), vec3(0.9, 0.92, 1.0), ridges), crimp);
		ALBEDO = col;
		ROUGHNESS = mix(0.32, 0.5, crimp);
		METALLIC = 0.25;
		SPECULAR = 0.6;
		// light seeping out: along the torn seam and round the outline, growing with `leak`
		float seam = exp(-tear_d * 90.0);
		float rim = exp(-edge_in * 55.0);
		float seep = max(seam, rim * 0.8);
		EMISSION = col * 0.1 + leak_colour * seep * (leak * 1.6) * (0.75 + 0.25 * sin(TIME * 0.0 + v * 40.0));
	}
}
