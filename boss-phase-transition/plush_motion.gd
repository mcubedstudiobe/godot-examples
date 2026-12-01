class_name PlushMotion
extends SkeletonModifier3D
## Keeps the plush alive on top of its clip: it breathes and blinks all the time, and it puts each hand where the
## fight wants it. A SkeletonModifier3D only adds to the pose for this frame, so nothing drifts.
##
## The fight code (boss.gd, knight.gd) sets numbers and hand targets; this node turns them into bones every
## frame. Targets are in the plush's own space: +Y up, +Z in front of it, +X to its left, in metres.
##
##   look_yaw, pitch, tilt   the head turns toward the camera, nods and tips, in degrees
##   lean                    the body leans forward (positive) from the hips, in degrees
##   twist                   the hips turn about the vertical, in degrees
##   shift                   the body moves (x, y, z) in metres: a lunge, a sway, a recoil
##   wide, lid               eyes opened wide, or held half shut
##   hand_l, hand_r          where each wrist should be; elbow_l, elbow_r say which way each elbow bends
##   rate                    how fast the breathing runs: 1 is the plush's own pace

const BEAT := 104.0 ## breaths' tempo, beats per minute

## The plush's shader material, for blinking and the eyes.
var material: ShaderMaterial
var time := 0.0
var next_blink := 1.9
var blink := 0.0

var look_yaw := 0.0
var pitch := 0.0
var tilt := 0.0
var lean := 0.0
var twist := 0.0
var shift := Vector3.ZERO
var wide := 0.0
var lid := 0.0
## How fast the breathing runs, as a multiple of the plush's own pace. The boss's idle gets quicker when it is angry.
var rate := 1.0
## 0 to 1: how deep the breaths are (a long, slow breather is 1).
var breath_depth := 1.0
## The plush's arms are short stumps, so each arm bone is stretched this much along its length to let a hand reach.
var arm_stretch := 1.6
var hand_l := Vector3(0.38, 0.62, 0.2)
var hand_r := Vector3(-0.38, 0.62, 0.2)
var elbow_l := Vector3(0.6, -1.0, -0.2)
var elbow_r := Vector3(-0.6, -1.0, -0.2)
## Which way each hand's thumb points, in the plush's own space.
var thumb_l := Vector3.UP
var thumb_r := Vector3.UP
## The head bone in world space as it is after this modifier has turned it.
var head_world := Transform3D.IDENTITY
var hand_world_l := Transform3D.IDENTITY
var hand_world_r := Transform3D.IDENTITY
## Things worn on a bone: a BoneAttachment3D does not see the turns this node makes after the clip, so each one is
## placed here, from the bone's pose, every frame.
var riders: Array[Node3D] = []
var rider_bones: Array[StringName] = []
var rider_local: Array[Transform3D] = []
var lengths := {}


## Make `node` ride on a bone. Its transform now, in the plush's own space in the rest pose, is where it sits on the bone.
func follow(bone: StringName, node: Node3D) -> void:
	var skeleton := get_skeleton()
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone(bone))
	riders.append(node)
	rider_bones.append(bone)
	rider_local.append(rest.affine_inverse() * node.transform)
	node.top_level = true


func reset() -> void:
	look_yaw = 0.0
	pitch = 0.0
	tilt = 0.0
	lean = 0.0
	twist = 0.0
	shift = Vector3.ZERO
	wide = 0.0
	lid = 0.0
	breath_depth = 1.0


func _process_modification_with_delta(delta: float) -> void:
	time += delta * rate
	var skeleton := get_skeleton()
	if lengths.is_empty():
		_measure(skeleton)
	var beat := time * BEAT / 60.0 * TAU
	var breath := sin(beat * 0.25) * breath_depth
	# The body: a slow breath at rest, and the fight's own shifts on top.
	_lift(skeleton, Vector3(0.0, (breath * 0.5 + 0.5) * 0.016 * (0.5 + breath_depth) + shift.y, shift.z) + Vector3(shift.x, 0.0, 0.0))
	_turn(skeleton, &"DEF-hips", Vector3(lean, twist, 0.0))
	var i := skeleton.find_bone(&"DEF-head")
	var head_turn := Quaternion.from_euler(Vector3(pitch + breath * 1.2, twist - look_yaw, tilt) * PI / 180.0)
	skeleton.set_bone_pose_rotation(i, skeleton.get_bone_pose_rotation(i) * head_turn)
	_arm(skeleton, "L", hand_l, elbow_l, thumb_l)
	_arm(skeleton, "R", hand_r, elbow_r, thumb_r)
	head_world = skeleton.global_transform * skeleton.get_bone_global_pose(i)
	hand_world_l = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(&"DEF-hand.L"))
	hand_world_r = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(&"DEF-hand.R"))
	for r in riders.size():
		riders[r].global_transform = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(rider_bones[r])) * rider_local[r]
	_blink(delta * rate)


## The lengths of the upper arm and the forearm, taken from the rest pose.
func _measure(skeleton: Skeleton3D) -> void:
	for side in ["L", "R"]:
		var upper := skeleton.get_bone_global_rest(skeleton.find_bone("DEF-upper_arm." + side)).origin
		var fore := skeleton.get_bone_global_rest(skeleton.find_bone("DEF-forearm." + side)).origin
		var hand := skeleton.get_bone_global_rest(skeleton.find_bone("DEF-hand." + side)).origin
		lengths[side] = [upper.distance_to(fore) * arm_stretch, fore.distance_to(hand) * arm_stretch]


## Two-bone reach: the shoulder stays where the body carries it, the wrist goes to the target, and the elbow
## bends toward `pole`. The hand's thumb follows `thumb`.
func _arm(skeleton: Skeleton3D, side: String, target: Vector3, pole: Vector3, thumb: Vector3) -> void:
	var upper_bone := skeleton.find_bone("DEF-upper_arm." + side)
	var shoulder := skeleton.get_bone_global_pose(upper_bone).origin
	var l1: float = lengths[side][0]
	var l2: float = lengths[side][1]
	var reach := target - shoulder
	var dist := clampf(reach.length(), absf(l1 - l2) + 0.002, (l1 + l2) * 0.999)
	var along := reach.normalized()
	var a := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(l1 * l1 - a * a, 0.0))
	var bend := (pole - along * pole.dot(along)).normalized()
	var elbow := shoulder + along * a + bend * h
	var wrist := shoulder + along * dist
	_aim(skeleton, "DEF-upper_arm." + side, elbow - shoulder, arm_stretch)
	_aim(skeleton, "DEF-forearm." + side, wrist - elbow, arm_stretch)
	_frame(skeleton, "DEF-hand." + side, wrist - elbow, thumb)


func _blink(delta: float) -> void:
	next_blink -= delta
	if next_blink <= 0.0:
		blink = 1.0
		next_blink = 2.2 + fmod(time * 7.31, 1.6)
	blink = move_toward(blink, 0.0, delta * 7.0)
	if material != null:
		material.set_shader_parameter(&"blink", blink)
		material.set_shader_parameter(&"lid", lid)
		material.set_shader_parameter(&"wide", wide)


func _turn(skeleton: Skeleton3D, bone: StringName, degrees: Vector3) -> void:
	var i := skeleton.find_bone(bone)
	var turn := Quaternion.from_euler(degrees * PI / 180.0)
	skeleton.set_bone_pose_rotation(i, skeleton.get_bone_pose_rotation(i) * turn)


func _lift(skeleton: Skeleton3D, offset: Vector3) -> void:
	skeleton.set_bone_pose_position(0, skeleton.get_bone_pose_position(0) + offset)


## Point a bone's own Y axis (the way the limb runs) along a direction in skeleton space, stretched along its length.
func _aim(skeleton: Skeleton3D, bone: StringName, direction: Vector3, stretch: float) -> void:
	var i := skeleton.find_bone(bone)
	var pose := skeleton.get_bone_global_pose(i)
	var turned := Basis(Quaternion(pose.basis.orthonormalized().y, direction.normalized())) * pose.basis.orthonormalized()
	pose.basis = turned * Basis.from_scale(Vector3(1.0, stretch, 1.0))
	skeleton.set_bone_global_pose(i, pose)


## Set a bone's whole frame: Y along the limb, X as close to the hint as that allows.
func _frame(skeleton: Skeleton3D, bone: StringName, along: Vector3, across: Vector3) -> void:
	var i := skeleton.find_bone(bone)
	var pose := skeleton.get_bone_global_pose(i)
	var x := (across - along.normalized() * across.dot(along.normalized())).normalized()
	pose.basis = Basis(x, along.normalized(), x.cross(along.normalized()))
	skeleton.set_bone_global_pose(i, pose)
