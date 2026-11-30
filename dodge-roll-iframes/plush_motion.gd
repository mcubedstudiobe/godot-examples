class_name PlushMotion
extends SkeletonModifier3D
## Keeps a plush alive on top of its clip: it breathes and blinks all the time, and the owner sets how
## it feels. A SkeletonModifier3D only adds to the pose for this frame, so nothing drifts.
##
##   look_yaw, pitch, tilt   the body turns toward the camera, nods and leans, in degrees
##   wide, lid               eyes opened wide, or held half shut (annoyed, or smug)
##   flinch                  a jerk away from a hit, 1 down to 0
##   reach_amount            how far an arm is raised to reach `reach_target` (a world point)

const BEAT := 112.0 ## breaths' tempo, beats per minute
## How far past the hand bone the hand's ball is, in metres, so the ball (not the bone) lands on the target.
const HAND_BALL := 0.12

## The plush's shader material, for blinking and the eyes, and any others that share its eyes.
var material: ShaderMaterial
var extra_materials: Array[ShaderMaterial] = []
var time := 0.0
var next_blink := 1.9
var blink := 0.0

var look_yaw := 0.0
var pitch := 0.0
var tilt := 0.0
var wide := 0.0
var lid := 0.0
var flinch := 0.0
var rolling := false
var reach_side := &"L"
var reach_target := Vector3.ZERO
var reach_amount := 0.0
## True while the reaching arm is stretched past its resting length; it is put back when the reach ends.
var stretched := false
## The forearm gives to reach a dart that is further than the arm is long, the way a plush limb does. The reach keeps a
## little slack so the elbow still bends.
const ARM_SLACK := 0.9
## The head bone in world space as it is after this modifier has turned it. Something stuck to the head follows
## this, because a BoneAttachment3D does not see the turn.
var head_world := Transform3D.IDENTITY
## Nodes that ride on the head, with where each sits in the head's own space.
var riders: Array[Node3D] = []
var rider_local: Array[Transform3D] = []


## Make `node` ride on the head, at the transform it has now in the head's space.
func follow_head(node: Node3D) -> void:
	riders.append(node)
	rider_local.append(node.transform)
	node.top_level = true


func reset() -> void:
	look_yaw = 0.0
	pitch = 0.0
	tilt = 0.0
	wide = 0.0
	lid = 0.0
	flinch = 0.0
	reach_amount = 0.0
	rolling = false


func _process_modification_with_delta(delta: float) -> void:
	time += delta
	var skeleton := get_skeleton()
	var breath := sin(time * BEAT / 60.0 * TAU * 0.25)
	var i := skeleton.find_bone(&"DEF-head")
	var turn := Quaternion.from_euler(Vector3(pitch - flinch * 7.0 + breath * 1.2, -look_yaw, tilt) * PI / 180.0)
	skeleton.set_bone_pose_rotation(i, skeleton.get_bone_pose_rotation(i) * turn)
	head_world = skeleton.global_transform * skeleton.get_bone_global_pose(i)
	for r in riders.size():
		riders[r].global_transform = head_world * rider_local[r]
	next_blink -= delta
	if next_blink <= 0.0:
		blink = 1.0
		next_blink = 2.2 + fmod(time * 7.31, 1.6)
	blink = move_toward(blink, 0.0, delta * 7.0)
	if reach_amount <= 0.001 and stretched:
		_unstretch(skeleton)
	if reach_amount > 0.001:
		_reach(skeleton, StringName("DEF-upper_arm.%s" % reach_side), StringName("DEF-forearm.%s" % reach_side), StringName("DEF-hand.%s" % reach_side))
	for m in [material] + extra_materials:
		if m != null:
			m.set_shader_parameter(&"blink", blink)
			m.set_shader_parameter(&"lid", lid)
			m.set_shader_parameter(&"wide", wide)


## Two-bone reach: the shoulder and elbow bend so the hand's ball lands on `reach_target`.
func _reach(skeleton: Skeleton3D, upper: StringName, fore: StringName, hand: StringName) -> void:
	var bu := skeleton.find_bone(upper)
	var bf := skeleton.find_bone(fore)
	var bh := skeleton.find_bone(hand)
	var target := skeleton.global_transform.affine_inverse() * reach_target
	var shoulder := skeleton.get_bone_global_pose(bu).origin
	var l1 := skeleton.get_bone_rest(bf).origin.length()
	var l2 := skeleton.get_bone_rest(bh).origin.length() + HAND_BALL
	var to_target := target - shoulder
	# Only the forearm gives, like a rubber limb: the ball is scaled back so it stays round.
	var fore_len := l2 - HAND_BALL
	var stretch := maxf(1.0, (to_target.length() / ARM_SLACK - l1 - HAND_BALL) / fore_len)
	stretch = lerpf(1.0, stretch, reach_amount)
	l2 = fore_len * stretch + HAND_BALL
	var d := clampf(to_target.length(), absf(l1 - l2) + 0.02, l1 + l2 - 0.005)
	var dir := to_target.normalized()
	var side := 1.0 if reach_side == &"L" else -1.0
	var pole := Vector3(side * 0.8, -0.5, -0.4).normalized()
	var axis := dir.cross(pole).normalized()
	var a := acos(clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0))
	var upper_dir := dir.rotated(axis, -a * side)
	var elbow := shoulder + upper_dir * l1
	var fore_dir := (shoulder + dir * d - elbow).normalized()
	skeleton.set_bone_pose_scale(bf, Vector3(1.0, stretch, 1.0))
	skeleton.set_bone_pose_scale(bh, Vector3(1.0, 1.0 / stretch, 1.0))
	stretched = true
	_aim(skeleton, bu, upper_dir, reach_amount)
	_aim(skeleton, bf, fore_dir, reach_amount)
	_aim(skeleton, bh, fore_dir, reach_amount)


func _unstretch(skeleton: Skeleton3D) -> void:
	for part in [&"forearm", &"hand"]:
		for side in [&"L", &"R"]:
			skeleton.set_bone_pose_scale(skeleton.find_bone(StringName("DEF-%s.%s" % [part, side])), Vector3.ONE)
	stretched = false


## Turn a bone so its length axis (+Y) points along `dir`, `amount` of the way from where it was.
func _aim(skeleton: Skeleton3D, bone: int, dir: Vector3, amount: float) -> void:
	var g := skeleton.get_bone_global_pose(bone)
	var now := (g.basis * Vector3.UP).normalized()
	var turned := Basis(Quaternion(now, dir)) * g.basis
	var parent := skeleton.get_bone_parent(bone)
	var local := skeleton.get_bone_global_pose(parent).basis.inverse() * turned
	var q := skeleton.get_bone_pose_rotation(bone).slerp(local.get_rotation_quaternion(), amount)
	skeleton.set_bone_pose_rotation(bone, q)
