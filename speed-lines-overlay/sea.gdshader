shader_type spatial;
render_mode cull_disabled;
// The sea under the pier at sunset: a deep teal toward the pier, going to a warm peach where it meets the glow of the horizon, with slow long ripples, a
// brighter sparkle on the crests and a soft sheen of the sky laid over it. It is drawn from the world position, so it never swims with the camera.
uniform vec3 deep : source_color = vec3(0.07, 0.2, 0.3);
uniform vec3 shallow : source_color = vec3(0.16, 0.44, 0.5);
uniform vec3 horizon : source_color = vec3(1.0, 0.66, 0.5);
uniform float clock = 0.0;
varying vec3 world;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	float ripple = noise(p * vec2(0.35, 0.18) + vec2(clock * 0.05, clock * 0.12)) * 0.6 + noise(p * vec2(0.9, 0.5) + vec2(-clock * 0.08, clock * 0.2)) * 0.4;
	float crest = smoothstep(0.62, 0.8, ripple);
	vec3 base = mix(deep, shallow, ripple);
	float dist = length(world.xz - vec2(world.x * 0.0, 0.0));
	float far = smoothstep(14.0, 120.0, distance(world, CAMERA_POSITION_WORLD));
	vec3 c = mix(base, horizon * 0.8, far * 0.75);
	c += vec3(1.0, 0.75, 0.55) * crest * 0.25 * (0.4 + far);
	ALBEDO = c;
	ROUGHNESS = 0.35;
	SPECULAR = 0.6;
	EMISSION = c * 0.12;
}
