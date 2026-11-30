shader_type spatial;
render_mode cull_disabled;
// A hanging vine: a thin stem with leaves down its length, drawn on a strip. It is pinned at the top and
// sways more the further down it hangs, on a slow breeze that depends on where it hangs.

uniform vec3 leaf_colour : source_color = vec3(0.26, 0.55, 0.14);
uniform vec3 leaf_tip : source_color = vec3(0.65, 0.85, 0.3);
uniform vec3 stem_colour : source_color = vec3(0.14, 0.2, 0.08);
uniform float sway = 0.12;

varying float hang;

float hash11(float x) {
	return fract(sin(x * 127.1) * 43758.5453);
}

void vertex() {
	hang = UV.y;
	vec3 world = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float swing = sin(TIME * 1.1 + world.x * 0.9 + world.z * 0.7) + 0.4 * sin(TIME * 2.3 + world.x * 1.7);
	VERTEX.x += swing * sway * hang * hang;
	VERTEX.z += cos(TIME * 0.9 + world.x * 1.2) * sway * 0.6 * hang * hang;
}

void fragment() {
	float y = UV.y * 14.0;
	float seg = floor(y);
	float side = hash11(seg * 3.1) > 0.5 ? 1.0 : -1.0;
	vec2 p = vec2((UV.x - 0.5) * 2.0, fract(y) - 0.5);
	float stem = smoothstep(0.16, 0.12, abs(p.x));
	// Each leaf: a pointed blade leaning out to one side of the stem.
	vec2 q = vec2((p.x - side * 0.1) * side, p.y);
	float reach = clamp(q.x / 0.85, 0.0, 1.0);
	float leaf = step(0.0, q.x) * step(abs(q.y), 0.3 * sin(reach * 3.14159) + 0.001);
	float cut = max(stem, leaf);
	if (cut < 0.5) {
		discard;
	}
	vec3 col = mix(stem_colour, mix(leaf_colour, leaf_tip, smoothstep(-0.3, 0.4, p.x * side)), leaf);
	ALBEDO = col;
	ROUGHNESS = 0.7;
	SPECULAR = 0.3;
	BACKLIGHT = leaf * leaf_colour * 0.6;
}
