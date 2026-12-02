shader_type canvas_item;
// Speed lines in one shader on one full-screen rectangle. Every pixel measures its angle and its distance from the character, then the angle is cut into thin
// lanes with floor(), each lane breaks into dashes with fract() of the distance plus a phase that slides outward, and two masks fade the lines out toward the
// middle and clear a disc round the character. Before the lanes the rectangle is only a flat wash, so the rectangle itself can be seen. Distances are in half short sides of the screen, so the lines are the same size in pixels in a tall window and a wide one.

const float LANE_COUNT = 64.0;
// Lanes that stay empty, so the lines have gaps between them.
const float LANE_SKIP = 0.3;
// Half the width of a line, in half short sides, at the middle of the screen and at its edge.
const float LINE_WIDTH_NEAR = 0.008;
const float LINE_WIDTH_FAR = 0.016;
// How far from the character the lines are fully strong, in half short sides. Closer than this they fade out toward the middle.
const float EDGE_START = 1.0;
// The clear disc round the character, in character heights, and how soft its rim is.
const float CLEAR_RADIUS = 0.62;
const float CLEAR_SOFT = 0.2;
const vec3 LINE_COLOUR = vec3(1.0, 0.97, 0.9);
// The first step: the bare rectangle, a flat cool wash across the whole screen.
const vec4 WASH = vec4(0.55, 0.85, 1.0, 0.45);

// The character's place on the screen and its height there, in canvas pixels; the canvas's size.
uniform vec2 centre = vec2(0.0);
uniform float body_px = 100.0;
uniform vec2 canvas_size = vec2(480.0, 270.0);
// How strong the lines are, as an alpha (the script smooths it toward the skater's speed and caps it), and the dashes' clock.
uniform float intensity = 1.0;
uniform float phase = 0.0;
// The steps, switched on one after another: lanes instead of the flat wash, dashes instead of whole lanes, a hash per lane for the dash's length, speed and offset, and the two masks.
uniform bool lanes = true;
uniform bool dashes = true;
uniform bool per_lane = true;
uniform bool masks = true;

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

void fragment() {
	// The first step is only the rectangle: a flat wash. From the second, the lines.
	vec4 result = vec4(WASH.rgb, WASH.a * clamp(intensity, 0.0, 1.0));
	if (lanes) {
		vec2 d = UV * canvas_size - centre;
		float half_short = 0.5 * min(canvas_size.x, canvas_size.y);
		float radius = length(d) / half_short;
		float turns = atan(d.y, d.x) / TAU + 0.5;
		float lane = floor(turns * LANE_COUNT);
		// How far the pixel is from the middle line of its lane, across the lane, in half short sides.
		float across = (fract(turns * LANE_COUNT) - 0.5) / LANE_COUNT * TAU * radius;
		float half_width = mix(LINE_WIDTH_NEAR, LINE_WIDTH_FAR, clamp(radius, 0.0, 1.0));
		float line = 1.0 - smoothstep(half_width * 0.55, half_width, abs(across));
		line *= step(LANE_SKIP, hash(lane));
		float alpha = line;
		if (dashes) {
			// Every lane gets its own dash length, speed and offset, or the dashes march in step.
			float length_of_dash = per_lane ? mix(0.45, 1.1, hash(lane + 7.0)) : 0.75;
			float speed = per_lane ? mix(0.5, 1.5, hash(lane + 17.0)) : 1.0;
			float offset = per_lane ? hash(lane + 31.0) : 0.0;
			float f = fract(radius / length_of_dash - phase * speed + offset);
			float duty = 0.46;
			float dash = smoothstep(0.0, duty * 0.8, f) * (1.0 - smoothstep(duty - 0.04, duty, f));
			alpha *= dash;
		}
		if (masks) {
			float fade = smoothstep(0.0, EDGE_START, radius);
			float clear = smoothstep(CLEAR_RADIUS * body_px, (CLEAR_RADIUS + CLEAR_SOFT) * body_px, length(d));
			alpha *= fade * clear;
		}
		result = vec4(LINE_COLOUR, alpha * clamp(intensity, 0.0, 1.0));
	}
	COLOR = result;
}
