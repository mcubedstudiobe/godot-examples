shader_type spatial;
// The rolling ball: a glossy painted toy ball with six coloured gores, white caps at the poles and a thin gold band round the middle.
// Worked out in the ball's own space, so the paint turns with it as it rolls.

uniform vec3 red : source_color = vec3(0.95, 0.27, 0.3);
uniform vec3 yellow : source_color = vec3(1.0, 0.78, 0.2);
uniform vec3 teal : source_color = vec3(0.1, 0.72, 0.72);
uniform vec3 cream : source_color = vec3(1.0, 0.94, 0.82);

varying vec3 local;

void vertex() {
	local = normalize(VERTEX);
}

void fragment() {
	float angle = atan(local.z, local.x);
	float gore = floor((angle / 6.2831853 + 0.5) * 6.0);
	float k = mod(gore, 3.0);
	vec3 col = k < 0.5 ? red : (k < 1.5 ? yellow : teal);
	float cap = smoothstep(0.8, 0.86, abs(local.y));
	col = mix(col, cream, cap);
	float band = smoothstep(0.045, 0.03, abs(local.y));
	col = mix(col, vec3(1.0, 0.82, 0.3), band);
	ALBEDO = col;
	ROUGHNESS = 0.3;
	SPECULAR = 0.6;
	RIM = 0.25;
	RIM_TINT = 0.6;
}
