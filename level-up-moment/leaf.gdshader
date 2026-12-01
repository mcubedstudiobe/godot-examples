shader_type spatial;
render_mode cull_disabled;
// A turnip leaf: a light stem that deepens to green along the blade, a pale midrib, and a sway on the wind that grows
// toward the tip. The sway runs on TIME, so it goes on while the game is held. `shake` adds a fast tremble for the
// strain of being pulled.

uniform float seed_value = 1.0;
uniform float radius = 0.15;
uniform float shake = 0.0;
uniform vec3 stem : source_color = vec3(0.62, 0.8, 0.3);
uniform vec3 blade : source_color = vec3(0.16, 0.5, 0.18);
uniform vec3 tip : source_color = vec3(0.3, 0.64, 0.2);

varying float along;
varying float across;

void vertex() {
	along = UV.y;
	across = UV.x;
	float reach = along * along;
	float phase = seed_value + dot(VERTEX.xz, vec2(3.1, 2.3)) * 2.0;
	vec3 sway = vec3(sin(TIME * 1.5 + phase), 0.35 * sin(TIME * 2.1 + phase * 1.3), cos(TIME * 1.2 + phase)) * 0.045 * radius * 6.0 * reach;
	vec3 tremble = vec3(sin(TIME * 41.0 + phase * 3.0), 0.0, cos(TIME * 37.0 + phase * 2.0)) * 0.05 * radius * 6.0 * reach * shake;
	VERTEX += sway + tremble;
}

void fragment() {
	vec3 col = mix(stem, blade, smoothstep(0.08, 0.35, along));
	col = mix(col, tip, smoothstep(0.7, 1.0, along) * 0.6);
	float rib = smoothstep(0.16, 0.0, abs(across)) * smoothstep(0.05, 0.3, along);
	col = mix(col, vec3(0.78, 0.9, 0.5), rib * 0.55);
	ALBEDO = col;
	ROUGHNESS = 0.5;
	SPECULAR = 0.5;
	BACKLIGHT = col * 0.45;
}
