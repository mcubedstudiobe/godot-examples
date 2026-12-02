// How a spectator arrives: it pops up from nothing the moment its job seats it, over `pop_time` seconds, with a small overshoot, and sways a little afterwards.
// `born` is the crowd clock at the moment the spectator was seated, set per spectator when its job runs; a spectator that has not been seated yet is not there.
// The clock is the demo's own (a global uniform it counts itself), never the engine's TIME, so a run repeats exactly.

global uniform float crowd_clock;
uniform float pop_time = 0.3;
uniform float sway_rate = 2.2;
uniform float sway_amount = 0.04;
instance uniform float born = 1.0e6;
instance uniform float phase = 0.0;

vec3 crowd_vertex(vec3 v) {
	float age = crowd_clock - born;
	float k = clamp(age / pop_time, 0.0, 1.0);
	float back = 2.2;
	float m = k - 1.0; // never above zero: written as products, because pow() is undefined for a negative base
	float s = 1.0 + (back + 1.0) * m * m * m + back * m * m;
	s = age < 0.0 ? 0.0 : s;
	v *= s;
	v.x += sin(crowd_clock * sway_rate + phase) * sway_amount * v.y;
	return v;
}
