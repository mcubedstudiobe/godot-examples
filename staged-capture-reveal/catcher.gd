class_name Catcher
extends Plush
## The plush who throws the capsule and then can't look. It keeps moving the whole time and never dances: it holds the capsule
## ready, winds up and throws, then watches it fall. While the capsule rocks and waits it leans in further with every pause, holds
## its breath, covers its eyes with its paws and peeks through them. It cheers at the click and gets rained on at the pop.
##
## Everything it does is a pose the lesson asks for with `enter()`. The numbers it chases (the goals below) are set from the
## pose each tick, and the body eases toward them, so a pose is never a pop.

enum Pose { READY, WINDUP, THROW, WATCH, QUIET, FLINCH, CHEER, SMALL_CHEER, RAINED, SHRUG }

## Where the plush's paws hold the capsule, in its own space: +Y up, +Z in front, +X to its left.
const HOLD_L := Vector3(0.2, 0.36, 0.34)
const HOLD_R := Vector3(-0.2, 0.36, 0.34)
const REST_L := Vector3(0.4, 0.52, 0.14)
const REST_R := Vector3(-0.4, 0.52, 0.14)
## The paws over the eyes, and the same paws a little apart to peek.
const FACE_L := Vector3(0.11, 0.84, 0.52)
const FACE_R := Vector3(-0.11, 0.84, 0.52)
const PEEK_SPREAD := 0.09
## The most the eyelids close: the plush's fully shut eyes draw as a swirl, so the squint stops short of it.
const LID_MAX := 0.55
## How far the body bends toward the capsule in the quiet, for the first pause and for each pause after it, in degrees.
const LEAN_FIRST := 7.0
const LEAN_MORE := 3.5
const LEAN_MAX := 20.0
## Only this share of the lean is forward; the rest is a roll toward the capsule, so the face stays turned to the camera.
const LEAN_FORWARD_SHARE := 0.3
## A pause shorter than this only leans; longer ones raise the paws toward the eyes, and at `COVER_FULL` they cover them.
const COVER_FROM := 0.3
const COVER_FULL := 0.95
## The last part of a long pause, in seconds, in which the plush peeks through its paws.
const PEEK_SECONDS := 0.3
## Which way the body rolls to lean toward the capsule (the screen's right): 1 or -1.
const ROLL_TOWARD := -1.0
const POSE_RATE := 11.0
const FACE_RATE := 15.0

var pose := Pose.READY
var pose_time := 0.0
var clock := 0.0
## What the pose is heading for.
var goal_lean := 0.0
var goal_roll := 0.0
var goal_twist := 0.0
var goal_pitch := 0.0
var goal_shift := Vector3.ZERO
var goal_hand_l := HOLD_L
var goal_hand_r := HOLD_R
var goal_stretch := PlushMotion.REACH_STRETCH
var goal_lid := 0.1
var goal_wide := 0.0
var goal_strain := 0.0
var goal_breath := 1.0
var goal_mouth := Vector3.ZERO
## Where the plush looks, in the world, and how much of the way its head turns to it.
var look_world := Vector3.ZERO
var look_share := 0.85
## The pause in progress: how long it is, and its place in the series (the first is 0). Set by `enter(Pose.QUIET, ...)`.
var quiet_seconds := 0.0
var quiet_index := 0
## How hard the capsule has just rocked, 0 to 1, for the flinch.
var flinch_time := 0.0
## The share of the paws' way to the face they have made, and of the peek they have opened (read by the capture log).
var cover := 0.0
var peeking := 0.0
## Extra lift from a hop, in metres.
var hop := 0.0


func _dress() -> void:
	tint.set_shader_parameter(&"outfit", 4)
	motion.thumb_l = Vector3.UP
	motion.thumb_r = Vector3.UP
	motion.elbow_l = Vector3(0.6, -1.0, -0.3)
	motion.elbow_r = Vector3(-0.6, -1.0, -0.3)
	reset_pose()


func reset_pose() -> void:
	pose = Pose.READY
	pose_time = 0.0
	goal_hand_l = HOLD_L
	goal_hand_r = HOLD_R
	goal_lean = 0.0
	goal_roll = 0.0
	goal_twist = 0.0
	goal_pitch = 0.0
	goal_shift = Vector3.ZERO
	goal_stretch = PlushMotion.REACH_STRETCH
	goal_lid = 0.1
	goal_wide = 0.0
	goal_strain = 0.0
	goal_breath = 1.0
	goal_mouth = Vector3.ZERO
	mouth_now = Vector3.ZERO
	cover = 0.0
	peeking = 0.0
	hop = 0.0
	motion.reset()
	motion.hand_l = HOLD_L
	motion.hand_r = HOLD_R
	motion.lid = 0.1
	update_mouth()


## Take a pose. `seconds` and `index` only matter for the quiet: how long this pause is and its place in the series.
func enter(next: Pose, seconds := 0.0, index := 0) -> void:
	pose = next
	pose_time = 0.0
	quiet_seconds = seconds
	quiet_index = index
	if next == Pose.FLINCH:
		flinch_time = 0.0


## The part of this pose that has passed, 0 to 1, over `seconds`.
func _along(seconds: float) -> float:
	return clampf(pose_time / maxf(seconds, 0.001), 0.0, 1.0)


func step(delta: float) -> void:
	clock += delta
	pose_time += delta
	_set_goals()
	var k := 1.0 - exp(-delta * POSE_RATE)
	var f := 1.0 - exp(-delta * FACE_RATE)
	motion.lean = lerpf(motion.lean, goal_lean, k)
	motion.roll = lerpf(motion.roll, goal_roll, k)
	motion.twist = lerpf(motion.twist, goal_twist, k)
	var turn := _head_turn()
	motion.look_yaw = lerpf(motion.look_yaw, turn.x, k)
	motion.pitch = lerpf(motion.pitch, goal_pitch + turn.y, k)
	motion.shift = motion.shift.lerp(goal_shift + Vector3(0.0, hop, 0.0), k)
	motion.arm_stretch = lerpf(motion.arm_stretch, goal_stretch, k)
	motion.strain = lerpf(motion.strain, goal_strain, k)
	motion.lid = lerpf(motion.lid, goal_lid, f)
	motion.wide = lerpf(motion.wide, goal_wide, f)
	motion.breath_depth = lerpf(motion.breath_depth, goal_breath, f)
	motion.hand_l = motion.hand_l.lerp(goal_hand_l, k)
	motion.hand_r = motion.hand_r.lerp(goal_hand_r, k)
	mouth_now = mouth_now.lerp(goal_mouth, f)
	update_mouth()


## How far the head turns to face `look_world`: yaw and pitch in degrees, a share of the way there.
func _head_turn() -> Vector2:
	var local := to_local(look_world)
	var yaw := rad_to_deg(atan2(local.x, maxf(local.z, 0.05)))
	var up := rad_to_deg(atan2(local.y - 0.75, Vector2(local.x, local.z).length()))
	return Vector2(clampf(yaw * look_share, -22.0, 22.0), clampf(-up * 0.35, -8.0, 8.0))


func _rest_hands(sway := 0.01) -> void:
	goal_hand_l = REST_L + Vector3(sin(clock * 1.7) * sway, sin(clock * 2.3) * sway * 1.2, 0.0)
	goal_hand_r = REST_R + Vector3(sin(clock * 1.9 + 1.0) * sway, sin(clock * 2.1) * sway * 1.2, 0.0)


func _set_goals() -> void:
	goal_stretch = PlushMotion.REACH_STRETCH
	goal_strain = 0.0
	goal_breath = 1.0
	goal_shift = Vector3.ZERO
	goal_pitch = 0.0
	goal_roll = 0.0
	goal_twist = 0.0
	goal_mouth = Vector3.ZERO
	goal_wide = 0.0
	goal_lid = 0.1
	hop = 0.0
	cover = 0.0
	peeking = 0.0
	match pose:
		Pose.READY:
			goal_hand_l = HOLD_L + Vector3(0.0, sin(clock * 3.1) * 0.01, 0.0)
			goal_hand_r = HOLD_R + Vector3(0.0, sin(clock * 3.1 + 0.5) * 0.01, 0.0)
			goal_lean = 3.0
			goal_wide = 0.2
			goal_mouth = Vector3(0.12, 0.03, 0.0)
		Pose.WINDUP:
			var back := ease(_along(0.2), -1.6)
			var swing := ease(clampf((pose_time - 0.2) / 0.1, 0.0, 1.0), 2.2)
			goal_hand_l = HOLD_L.lerp(Vector3(0.2, 0.24, 0.16), back).lerp(Vector3(0.2, 0.62, 0.5), swing)
			goal_hand_r = HOLD_R.lerp(Vector3(-0.2, 0.24, 0.16), back).lerp(Vector3(-0.2, 0.62, 0.5), swing)
			goal_lean = lerpf(3.0, -7.0, back) + 22.0 * swing
			goal_twist = 8.0 * swing
			goal_wide = 0.35
			goal_mouth = Vector3(0.14, 0.05, 0.0)
		Pose.THROW:
			goal_hand_l = Vector3(0.22, 0.66, 0.56)
			goal_hand_r = Vector3(-0.22, 0.66, 0.56)
			goal_lean = 10.0
			goal_twist = 8.0
			goal_wide = 0.4
			goal_mouth = Vector3(0.14, 0.06, 0.0)
		Pose.WATCH:
			_rest_hands()
			goal_lean = 3.0
			goal_roll = 4.0 * ROLL_TOWARD
			goal_twist = 4.0
			goal_wide = 0.3
		Pose.QUIET:
			_quiet()
		Pose.FLINCH:
			_flinch()
		Pose.CHEER:
			_cheer()
		Pose.SMALL_CHEER:
			var up := sin(_along(0.5) * PI)
			goal_hand_l = REST_L.lerp(Vector3(0.5, 0.86, 0.2), up)
			goal_hand_r = REST_R.lerp(Vector3(-0.5, 0.86, 0.2), up)
			goal_mouth = Vector3(0.16, 0.05, 0.3) * up
			goal_wide = 0.4 * up
			hop = 0.04 * up
			goal_lean = 2.0
		Pose.RAINED:
			_rained()
		Pose.SHRUG:
			var out := ease(_along(0.25), -1.4)
			goal_hand_l = REST_L.lerp(Vector3(0.62, 0.6, 0.18), out)
			goal_hand_r = REST_R.lerp(Vector3(-0.62, 0.6, 0.18), out)
			goal_pitch = 6.0 * out
			goal_lid = 0.1 + 0.3 * out
			goal_mouth = Vector3(0.13, 0.02, 0.0) * out
			goal_lean = -2.0


## The quiet: it leans in a little more each pause, holds its breath and, as the pauses grow, raises its paws over its eyes and
## peeks through them just before the capsule moves again.
func _quiet() -> void:
	var lean_in := minf(LEAN_FIRST + LEAN_MORE * quiet_index, LEAN_MAX)
	var settle := ease(_along(0.2), -1.5)
	goal_lean = lean_in * LEAN_FORWARD_SHARE * settle
	goal_roll = lean_in * ROLL_TOWARD * settle
	goal_twist = 4.0
	goal_shift = Vector3(0.0, -0.02 * settle, 0.03 * settle)
	goal_breath = lerpf(1.0, 0.0, settle)
	goal_strain = 0.18 * settle
	goal_wide = 0.45
	goal_mouth = Vector3(0.07, 0.04, 0.0) * settle
	var reach := clampf((quiet_seconds - COVER_FROM) / (COVER_FULL - COVER_FROM), 0.0, 1.0)
	cover = reach * ease(clampf((pose_time - 0.04) / 0.14, 0.0, 1.0), -1.6)
	var open := clampf((pose_time - (quiet_seconds - PEEK_SECONDS)) / 0.12, 0.0, 1.0) if reach > 0.55 else 0.0
	peeking = open * cover
	goal_hand_l = REST_L.lerp(FACE_L + Vector3(PEEK_SPREAD * peeking, 0.0, 0.0), cover)
	goal_hand_r = REST_R.lerp(FACE_R + Vector3(0.0, -0.05 * peeking, 0.0), cover)
	goal_lid = lerpf(0.1, LID_MAX, cover * (1.0 - peeking))
	goal_wide = lerpf(0.45, 0.65, peeking)
	goal_stretch = PlushMotion.REACH_STRETCH


## The capsule rocks: a start, a jerk back, then the paws clench.
func _flinch() -> void:
	flinch_time = pose_time
	var jolt := sin(_along(0.3) * PI)
	var held := 0.5 + 0.5 * jolt
	var lean_in := minf(LEAN_FIRST + LEAN_MORE * quiet_index, LEAN_MAX)
	goal_lean = (lean_in - 6.0 * jolt) * LEAN_FORWARD_SHARE
	goal_roll = (lean_in - 9.0 * jolt) * ROLL_TOWARD
	goal_twist = 4.0
	goal_breath = 0.0
	goal_strain = 0.3 + 0.3 * jolt
	goal_wide = 0.7
	goal_lid = 0.0
	goal_mouth = Vector3(0.09, 0.05, 0.0)
	goal_pitch = -3.0 * jolt
	var raised := clampf((quiet_seconds - COVER_FROM) / (COVER_FULL - COVER_FROM), 0.0, 1.0)
	goal_hand_l = REST_L.lerp(FACE_L + Vector3(0.0, 0.0, 0.0), raised * held)
	goal_hand_r = REST_R.lerp(FACE_R, raised * held)
	goal_lid = lerpf(0.0, LID_MAX, raised * held)


## The click: both paws up, a hop or two and a wide grin.
func _cheer() -> void:
	var up := ease(_along(0.2), -1.6)
	var hops := sin(clampf(pose_time / 0.7, 0.0, 1.0) * TAU) * (1.0 - clampf(pose_time / 1.1, 0.0, 1.0))
	hop = maxf(hops, 0.0) * 0.1
	goal_hand_l = REST_L.lerp(Vector3(0.42, 1.36, 0.1), up)
	goal_hand_r = REST_R.lerp(Vector3(-0.42, 1.36, 0.1), up)
	goal_stretch = lerpf(PlushMotion.REACH_STRETCH, 2.6, up)
	goal_lean = -5.0 * up
	goal_pitch = -7.0 * up
	goal_twist = 4.0
	goal_wide = 0.6
	goal_lid = 0.0
	goal_mouth = Vector3(0.24, 0.12, 0.85) * up
	goal_strain = 0.15
	goal_shift = Vector3(0.0, 0.03 * up, 0.0)


## The pop: a flinch, a hunch with the eyes shut, the paws over the head and a small shiver as the drizzle falls. The face stays
## turned to the camera, so the shut eyes and the open mouth read.
func _rained() -> void:
	var hunch := ease(_along(0.25), -1.6)
	goal_pitch = 3.0 * hunch
	goal_lean = 2.0 * hunch
	goal_shift = Vector3(0.0, -0.05 * hunch, 0.0)
	goal_hand_l = REST_L.lerp(Vector3(0.3, 1.12, 0.1), hunch)
	goal_hand_r = REST_R.lerp(Vector3(-0.3, 1.12, 0.1), hunch)
	goal_stretch = lerpf(PlushMotion.REACH_STRETCH, 2.2, hunch)
	goal_lid = lerpf(0.1, LID_MAX, hunch)
	goal_wide = 0.0
	goal_mouth = Vector3(0.1, 0.07, 0.0) * hunch
	goal_strain = 0.55 * hunch
	goal_twist = 2.0
