class_name PlushMotion
extends SkeletonModifier3D
## Keeps a plush alive on top of whatever its clips are playing: it breathes and blinks all the time, and the course's
## reactions (a flinch, an indignant glare, a dazed wobble) are added on top. A SkeletonModifier3D only adds to the pose for
## this frame, so nothing drifts.
##
## Everything is in the plush's own space, in degrees unless noted:
##
##   look_yaw, pitch, tilt   the head turns toward the camera, nods and tips
##   lean, twist, roll       the body leans from the hips (positive is forward), turns about the vertical and rocks side to side
##   shift                   the body moves (x, y, z) in metres: a recoil, a hop
##   wide, lid               eyes opened wide, or held half shut (a glare)
##   startled                0 to 1: both arms fly up, the eyes go wide
##   wobble                  0 to 1: a shiver through the arms and head that dies away on its own
##
## The node runs on its own clock, `time`, which counts the delta it is given: the engine's scaled delta, so a plush slows when
## the game is held for a few frames (see stomp.gd), and keeps breathing when the tree is paused.

const BEAT := 104.0 ## breaths' tempo, beats per minute
const WOBBLE_SECONDS := 1.1
const STARTLE_RATE := 14.0

## The shader material, for blinking and the eyes.
var material: ShaderMaterial
var time := 0.0
var next_blink := 1.9
var blink := 0.0
var look_yaw := 0.0
var pitch := 0.0
var tilt := 0.0
var lean := 0.0
var twist := 0.0
var roll := 0.0
var shift := Vector3.ZERO
var wide := 0.0
var lid := 0.0
var startled := 0.0
## What `startled` is moving toward.
var startle_goal := 0.0
var wobble := 0.0
## 0 to 1: how deep the breaths are.
var breath_depth := 1.0
## How many seconds of its own clock this node advanced on the last frame.
var last_step := 0.0
## Things worn on a bone: a BoneAttachment3D does not see the turns this node makes after the clip, so each one is placed
## here, from the bone's pose, every frame.
var riders: Array[Node3D] = []
var rider_bones: Array[StringName] = []
var rider_local: Array[Transform3D] = []
## An extra turn for each rider, in its own frame, on top of where it sits on the bone (a helmet knocked back off the face).
var rider_extra: Array[Transform3D] = []
var head_world := Transform3D.IDENTITY


## Make `node` ride on a bone. Its transform now, in the plush's own space in the rest pose, is where it sits on the bone.
func follow(bone: StringName, node: Node3D) -> void:
	var skeleton := get_skeleton()
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone(bone))
	riders.append(node)
	rider_bones.append(bone)
	rider_local.append(rest.affine_inverse() * node.transform)
	rider_extra.append(Transform3D.IDENTITY)
	node.top_level = true


func reset() -> void:
	look_yaw = 0.0
	pitch = 0.0
	tilt = 0.0
	lean = 0.0
	twist = 0.0
	roll = 0.0
	shift = Vector3.ZERO
	wide = 0.0
	lid = 0.0
	startled = 0.0
	startle_goal = 0.0
	wobble = 0.0
	breath_depth = 1.0


func _process_modification_with_delta(delta: float) -> void:
	last_step = delta
	time += delta
	var skeleton := get_skeleton()
	startled = move_toward(startled, startle_goal, STARTLE_RATE * delta)
	wobble = move_toward(wobble, 0.0, delta / WOBBLE_SECONDS)
	var beat := time * BEAT / 60.0 * TAU
	var breath := sin(beat * 0.25) * breath_depth
	var shake := wobble * wobble
	# The body: a slow breath at rest, and the course's own shifts on top.
	_lift(skeleton, Vector3(shift.x, (breath * 0.5 + 0.5) * 0.016 * (0.5 + breath_depth) + shift.y, shift.z))
	_turn(skeleton, &"DEF-hips", Vector3(lean, twist, roll))
	var head := skeleton.find_bone(&"DEF-head")
	var head_turn := Quaternion.from_euler(Vector3(pitch + breath * 1.2 + shake * 5.0 * sin(time * 11.0 + 0.7), twist - look_yaw, tilt + shake * 12.0 * sin(time * 13.0)) * PI / 180.0)
	skeleton.set_bone_pose_rotation(head, skeleton.get_bone_pose_rotation(head) * head_turn)
	# Positive turns lift the plush's left arm, negative lift its right.
	var arm_l := startled * (1.7 + 0.07 * sin(time * 43.0)) + shake * 0.9 * sin(time * 17.0)
	var arm_r := startled * (1.7 + 0.07 * sin(time * 43.0 + 1.0)) + shake * 0.9 * sin(time * 17.0 + 2.2)
	_arm(skeleton, &"DEF-upper_arm.L", arm_l)
	_arm(skeleton, &"DEF-upper_arm.R", -arm_r)
	_arm(skeleton, &"DEF-forearm.L", startled * 0.3 + shake * 0.35 * sin(time * 17.0 + 1.0))
	_arm(skeleton, &"DEF-forearm.R", -(startled * 0.3 + shake * 0.35 * sin(time * 17.0 + 3.0)))
	head_world = skeleton.global_transform * skeleton.get_bone_global_pose(head)
	for r in riders.size():
		riders[r].global_transform = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(rider_bones[r])) * rider_local[r] * rider_extra[r]
	_blink(delta)


func _blink(delta: float) -> void:
	next_blink -= delta
	if next_blink <= 0.0:
		blink = 1.0
		next_blink = 2.2 + fmod(time * 7.31, 1.6)
	blink = move_toward(blink, 0.0, delta * 7.0)
	if material != null:
		material.set_shader_parameter(&"blink", blink)
		material.set_shader_parameter(&"lid", lid)
		material.set_shader_parameter(&"wide", clampf(wide + startled, 0.0, 1.0))


func _turn(skeleton: Skeleton3D, bone: StringName, degrees: Vector3) -> void:
	var i := skeleton.find_bone(bone)
	var turn := Quaternion.from_euler(degrees * PI / 180.0)
	skeleton.set_bone_pose_rotation(i, skeleton.get_bone_pose_rotation(i) * turn)


## Turn an arm bone about its own back axis, on top of its animated pose.
func _arm(skeleton: Skeleton3D, bone: StringName, angle: float) -> void:
	if absf(angle) < 0.0001:
		return
	var i := skeleton.find_bone(bone)
	skeleton.set_bone_pose_rotation(i, skeleton.get_bone_pose_rotation(i) * Quaternion(Vector3.BACK, angle))


func _lift(skeleton: Skeleton3D, offset: Vector3) -> void:
	skeleton.set_bone_pose_position(0, skeleton.get_bone_pose_position(0) + offset)
