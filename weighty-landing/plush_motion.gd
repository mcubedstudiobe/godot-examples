class_name PlushMotion
extends SkeletonModifier3D
## Keeps a plush alive on top of whatever the AnimationTree is playing: it breathes and blinks all
## the time. Two reactions can be blended in: a startled look (arms up, eyes wide, a tremble) for a
## drum boom or a squeak, and a wobble that rings through the arms and head after a big landing.
## A SkeletonModifier3D only adds to the pose for this frame, so nothing drifts.

enum Pose { LIVE, STARTLED }

const HEAD := 1
const UPPER_ARM_L := 2
const FOREARM_L := 3
const UPPER_ARM_R := 5
const FOREARM_R := 6
const BLEND_RATE := 12.0
const WOBBLE_SECONDS := 1.1

## The shader material, for blinking and the eyes.
var material: ShaderMaterial
var pose := Pose.LIVE
## How strongly the arms and head are still shivering from a landing, 0 to 1.
var wobble := 0.0
var time := 0.0
var next_blink := 1.6
var blink := 0.0
var startled := 0.0


func _process_modification_with_delta(delta: float) -> void:
	time += delta
	var skeleton := get_skeleton()
	startled = move_toward(startled, 1.0 if pose == Pose.STARTLED else 0.0, BLEND_RATE * delta)
	wobble = move_toward(wobble, 0.0, delta / WOBBLE_SECONDS)
	# Breathing: the whole plush swells a touch.
	var breath := sin(time * TAU * 0.28)
	skeleton.set_bone_pose_scale(0, Vector3.ONE * (1.0 + breath * 0.012))
	var t := time
	var shake := wobble * wobble
	# Positive turns lift the plush's left arm, negative lift its right.
	var arm_l := startled * (1.7 + 0.07 * sin(t * 43.0)) + shake * 0.9 * sin(t * 17.0)
	var arm_r := startled * (1.7 + 0.07 * sin(t * 43.0 + 1.0)) + shake * 0.9 * sin(t * 17.0 + 2.2)
	_turn(skeleton, UPPER_ARM_L, Vector3.BACK, arm_l)
	_turn(skeleton, UPPER_ARM_R, Vector3.BACK, -arm_r)
	_turn(skeleton, FOREARM_L, Vector3.BACK, startled * 0.3 + shake * 0.35 * sin(t * 17.0 + 1.0))
	_turn(skeleton, FOREARM_R, Vector3.BACK, -(startled * 0.3 + shake * 0.35 * sin(t * 17.0 + 3.0)))
	_turn(skeleton, HEAD, Vector3.BACK, startled * 0.05 * sin(t * 34.0) + shake * 0.22 * sin(t * 13.0))
	_turn(skeleton, HEAD, Vector3.RIGHT, shake * 0.12 * sin(t * 11.0 + 0.7))
	_blink(delta)
	if material != null:
		material.set_shader_parameter(&"wide", clampf(startled, 0.0, 1.0))


## Turn a bone about one of its own axes, on top of its animated pose.
func _turn(skeleton: Skeleton3D, bone: int, axis: Vector3, angle: float) -> void:
	if absf(angle) < 0.0001:
		return
	skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone) * Quaternion(axis, angle))


func _blink(delta: float) -> void:
	next_blink -= delta
	if next_blink <= 0.0:
		blink = 1.0
		next_blink = 2.6 + 1.1 * sin(time * 0.7)
	blink = move_toward(blink, 0.0, delta * 7.0)
	if material != null:
		material.set_shader_parameter(&"blink", blink)
