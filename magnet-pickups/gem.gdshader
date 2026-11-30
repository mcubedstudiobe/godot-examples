shader_type spatial;
// A cut gem: a deep body colour lit from inside, bright rims, and a sparkle that skips from
// facet to facet as it turns.

uniform vec3 colour : source_color = vec3(0.9, 0.1, 0.35);
uniform float phase = 0.0;
uniform float charge = 0.0;

void fragment() {
	vec3 n = normalize(NORMAL);
	float rim = pow(1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0), 2.2);
	ALBEDO = colour * 0.5;
	METALLIC = 0.35;
	ROUGHNESS = 0.06;
	SPECULAR = 1.0;
	// A moving point of light, seen in each facet's normal.
	vec3 world_n = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float a = TIME * 1.7 + phase;
	float spark = pow(max(dot(world_n, normalize(vec3(sin(a), 0.7, cos(a)))), 0.0), 26.0);
	EMISSION = colour * (0.9 + 0.7 * charge) + vec3(1.0) * rim * 0.55 + vec3(1.0) * spark * 2.2;
}
