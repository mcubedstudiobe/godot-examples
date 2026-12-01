shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
#include "res://noise.gdshaderinc"
// Low golden haze: a big flat sheet of soft, slowly drifting cloud near the ground. It runs on the ambient clock (a global
// the scenery advances by real seconds), so it keeps drifting while the game is held for a few frames. It fades out toward the
// camera so it never covers a face, and thins to nothing at its edges, so no sheet is ever seen as a shape.

global uniform float ambient_clock;
uniform vec3 colour : source_color = vec3(1.0, 0.8, 0.5);
uniform float density = 0.5;
uniform float speed = 0.05;
uniform float scale = 0.22;
uniform float near_start = 2.2;
uniform float near_end = 6.0;
uniform float radius = 30.0;
uniform float brightness = 1.0;

varying vec3 world;
varying float view_depth;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	view_depth = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	vec2 p = world.xz * scale + vec2(ambient_clock * speed, ambient_clock * speed * 0.6);
	float n = fbm(p) * 0.65 + fbm(p * 2.3 + vec2(-ambient_clock * speed * 1.4, 3.0)) * 0.35;
	float cloud = smoothstep(0.35, 0.8, n);
	float edge = 1.0 - smoothstep(radius * 0.6, radius, length(world.xz - vec2(world.x, 0.0)));
	float near = smoothstep(near_start, near_end, view_depth);
	ALBEDO = colour * brightness;
	ALPHA = clamp(cloud * density * edge * near, 0.0, 1.0);
}
