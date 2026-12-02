class_name Shopper
extends Plush
## The plush at the machine. It presses the button with one paw, leans in until its nose is almost on the glass, follows each wheel
## with its head as the wheels stop one after another, holds its breath through the long last spin and cheers at the treat. It
## never dances: everything is a pose the shop asks for with `enter()`, and the body eases toward each pose's numbers.

enum Pose { WAIT, PRESS, PEER, BREATH, CHEER, DELIGHT }

const REST_L := Vector3(0.4, 0.52, 0.14)
const REST_R := Vector3(-0.4, 0.52, 0.14)
## The paws held up on its cheeks while it watches, and clasped low under its chin while it holds its breath. Never over the mouth.
const CHIN_L := Vector3(0.52, 0.64, 0.26)
const CHIN_R := Vector3(-0.52, 0.64, 0.26)
const POSE_RATE := 11.0
const FACE_RATE := 15.0
## How fast the button comes back up (depth per second) once the press pose has ended.
const BUTTON_RELEASE_RATE := 8.0
## How far the body leans toward the glass while peering, in degrees, and how much more it leans for each second of the tease.
const PEER_LEAN := 10.0
const BREATH_LEAN := 15.0
## Which way the body rolls toward the machine: the machine is on the plush's left.
const ROLL_TOWARD := 1.0
## The most the eyelids close.
const LID_MAX := 0.55

var pose := Pose.WAIT
var pose_time := 0.0
var clock := 0.0
var goal_lean := 0.0
var goal_roll := 0.0
var goal_twist := 0.0
var goal_pitch := 0.0
var goal_shift := Vector3.ZERO
var goal_hand_l := REST_L
var goal_hand_r := REST_R
var goal_stretch := PlushMotion.REACH_STRETCH
var goal_lid := 0.1
var goal_wide := 0.0
var goal_strain := 0.0
var goal_breath := 1.0
var goal_mouth := Vector3.ZERO
## Where the plush looks and how much of the way its head turns to it.
var look_world := Vector3.ZERO
var look_share := 1.0
## The button, in the world: the paw goes here for the press, and how far along the press is (0 to 1).
var button_world := Vector3.ZERO
var press_depth := 0.0
## Where the treat is held up for the cheer, in the plush's own space.
var hop := 0.0
## 0 to 1: how far into the long wait the plush is, which leans it in and quietens its breath.
var suspense := 0.0


func _dress() -> void:
	tint.set_shader_parameter(&"outfit", 5)
	motion.thumb_l = Vector3.UP
	motion.thumb_r = Vector3.UP
	motion.elbow_l = Vector3(0.6, -1.0, -0.3)
	motion.elbow_r = Vector3(-0.6, -1.0, -0.3)
	reset_pose()


func reset_pose() -> void:
	pose = Pose.WAIT
	pose_time = 0.0
	press_depth = 0.0
	suspense = 0.0
	hop = 0.0
	goal_hand_l = REST_L
	goal_hand_r = REST_R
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
	motion.reset()
	motion.hand_l = REST_L
	motion.hand_r = REST_R
	motion.lid = 0.1
	update_mouth()


func enter(next: Pose) -> void:
	pose = next
	pose_time = 0.0


func _along(seconds: float) -> float:
	return clampf(pose_time / maxf(seconds, 0.001), 0.0, 1.0)


func step(delta: float) -> void:
	clock += delta
	pose_time += delta
	_set_goals()
	if pose != Pose.PRESS:
		# The press pose ends a little before the paw has finished coming back, so the last of the depth is let go here.
		press_depth = move_toward(press_depth, 0.0, delta * BUTTON_RELEASE_RATE)
	var k := 1.0 - exp(-delta * POSE_RATE)
	var f := 1.0 - exp(-delta * FACE_RATE)
	motion.lean = lerpf(motion.lean, goal_lean, k)
	motion.roll = lerpf(motion.roll, goal_roll, k)
	motion.twist = lerpf(motion.twist, goal_twist, k)
	var turn := _head_turn()
	motion.look_yaw = lerpf(motion.look_yaw, turn.x, 1.0 - exp(-delta * 14.0))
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


## How far the head turns to face `look_world`: yaw and pitch in degrees.
func _head_turn() -> Vector2:
	var local := to_local(look_world)
	var yaw := rad_to_deg(atan2(local.x, maxf(local.z, 0.05)))
	var up := rad_to_deg(atan2(local.y - 0.75, Vector2(local.x, local.z).length()))
	return Vector2(clampf(yaw * look_share, -30.0, 30.0), clampf(-up * 0.35, -8.0, 8.0))


func _rest_hands(sway := 0.01) -> void:
	goal_hand_r = REST_R + Vector3(sin(clock * 1.9 + 1.0) * sway, sin(clock * 2.1) * sway * 1.2, 0.0)
	goal_hand_l = REST_L + Vector3(sin(clock * 1.7) * sway, sin(clock * 2.3) * sway * 1.2, 0.0)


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
	match pose:
		Pose.WAIT:
			_rest_hands()
			goal_lean = 2.0
			goal_wide = 0.25
			goal_mouth = Vector3(0.1, 0.03, 0.0)
		Pose.PRESS:
			_press()
		Pose.PEER:
			_peer()
		Pose.BREATH:
			_breath()
		Pose.CHEER:
			_cheer()
		Pose.DELIGHT:
			_delight()


## The paw goes to the button, presses and comes back. `press_depth` (0 to 1) is how far in it is, read by the shop.
func _press() -> void:
	var reach := to_local(button_world)
	var out := ease(_along(0.2), -1.5)
	var back := ease(clampf((pose_time - 0.28) / 0.16, 0.0, 1.0), 1.5)
	var amount := out * (1.0 - back)
	press_depth = clampf((pose_time - 0.16) / 0.06, 0.0, 1.0) * (1.0 - back)
	goal_hand_l = REST_L.lerp(reach + Vector3(0.0, 0.0, -0.02), amount)
	goal_hand_r = REST_R + Vector3(0.0, 0.0, 0.0)
	goal_stretch = lerpf(PlushMotion.REACH_STRETCH, 2.3, amount)
	goal_lean = 5.0 * amount
	goal_roll = 3.0 * ROLL_TOWARD * amount
	goal_wide = 0.35
	goal_mouth = Vector3(0.12, 0.04, 0.0)


## It leans toward the glass, paws up under its chin, and its head follows the wheel it is watching.
func _peer() -> void:
	var settle := ease(_along(0.3), -1.5)
	goal_lean = PEER_LEAN * settle
	goal_roll = 5.0 * ROLL_TOWARD * settle
	goal_shift = Vector3(0.0, -0.01 * settle, 0.06 * settle)
	goal_hand_l = REST_L.lerp(CHIN_L, settle)
	goal_hand_r = REST_R.lerp(CHIN_R, settle)
	goal_wide = 0.45
	goal_mouth = Vector3(0.08, 0.04, 0.0)
	goal_breath = 0.7


## The long last spin: it leans in further as the wheel slows, holds its breath and its paws come up under its nose.
func _breath() -> void:
	var settle := ease(_along(0.25), -1.5)
	var lean_in := lerpf(PEER_LEAN, BREATH_LEAN, suspense)
	goal_lean = lean_in * settle + PEER_LEAN * (1.0 - settle)
	goal_roll = 6.0 * ROLL_TOWARD
	goal_shift = Vector3(0.0, -0.015, 0.07 + 0.03 * suspense)
	goal_breath = lerpf(0.7, 0.0, settle)
	goal_strain = 0.2 * settle * (0.5 + 0.5 * suspense)
	goal_wide = 0.65
	goal_lid = 0.0
	goal_hand_l = CHIN_L.lerp(Vector3(0.14, 0.3, 0.5), settle)
	goal_hand_r = CHIN_R.lerp(Vector3(-0.14, 0.3, 0.5), settle)
	goal_mouth = Vector3(0.06, 0.03, 0.0) * settle


## The treat: both paws up, a hop or two and a wide grin.
func _cheer() -> void:
	var up := ease(_along(0.2), -1.6)
	var hops := sin(clampf(pose_time / 0.7, 0.0, 1.0) * TAU) * (1.0 - clampf(pose_time / 1.1, 0.0, 1.0))
	hop = maxf(hops, 0.0) * 0.1
	goal_hand_l = REST_L.lerp(Vector3(0.42, 1.34, 0.12), up)
	goal_hand_r = REST_R.lerp(Vector3(-0.42, 1.34, 0.12), up)
	goal_stretch = lerpf(PlushMotion.REACH_STRETCH, 2.6, up)
	goal_lean = -4.0 * up
	goal_pitch = -6.0 * up
	goal_twist = 4.0
	goal_wide = 0.6
	goal_lid = 0.0
	goal_mouth = Vector3(0.24, 0.12, 0.85) * up
	goal_strain = 0.15
	goal_shift = Vector3(0.0, 0.03 * up, 0.0)


## The taster plate: a happy little surprise, paws clasped up by its cheeks and a grin, with a small hop.
func _delight() -> void:
	var up := ease(_along(0.25), -1.5)
	hop = maxf(sin(clampf(pose_time / 0.5, 0.0, 1.0) * PI), 0.0) * 0.05
	goal_hand_l = REST_L.lerp(Vector3(0.46, 0.78, 0.22), up)
	goal_hand_r = REST_R.lerp(Vector3(-0.46, 0.78, 0.22), up)
	goal_stretch = lerpf(PlushMotion.REACH_STRETCH, 2.1, up)
	goal_lean = 1.0
	goal_roll = 3.0 * ROLL_TOWARD * up
	goal_wide = 0.5
	goal_lid = 0.0
	goal_mouth = Vector3(0.2, 0.09, 0.7) * up
	goal_strain = 0.1
