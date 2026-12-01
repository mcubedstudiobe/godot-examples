class_name PlushMotion
extends SkeletonModifier3D
## Keeps the plush alive on top of its clip: it breathes and blinks all the time, sits on a stool, and can lean, gasp
## and hug its knees. A SkeletonModifier3D only adds to the pose for this frame, so nothing drifts.
##
## The watcher code (watcher.gd) sets numbers; this node turns them into bones every frame. Targets are in the
## plush's own space: +Y up, +Z in front of it, +X to its left, in metres.
##
##   look_yaw, pitch, tilt   the head turns, nods and tips, in degrees
##   lean                    the body leans forward (positive) from the hips, in degrees
##   twist                   the hips turn about the vertical, in degrees
##   shift                   the body moves (x, y, z) in metres
##   wide, lid               eyes opened wide, or held half shut
##   mouth                   0 closed, 1 wide open (a gasp)
##   sit                     0 standing, 1 on the stool: thighs forward, shins hanging down
##   hug                     0 resting hands in the lap, 1 knees drawn up and held in both arms

const BEAT := 104.0 ## breaths' tempo, beats per minute
## Leg directions in the plush's own space (the right leg mirrors the x).
const THIGH_SIT := Vector3(0.18, -0.12, 1.0)
const SHIN_SIT := Vector3(0.04, -1.0, 0.08)
const THIGH_HUG := Vector3(0.5, 0.55, 1.0)
const SHIN_HUG := Vector3(0.25, -1.0, -0.1)
const LAP_L := Vector3(0.36, 0.3, 0.3)
const LAP_R := Vector3(-0.36, 0.3, 0.3)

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
var mouth := 0.0
var sit := 0.0
var hug := 0.0
## 0 to 1: how deep the breaths are.
var breath_depth := 1.0
## Each arm bone is stretched this much along its length so a hand can reach the knees.
var arm_stretch := 1.6
var hand_l := LAP_L
var hand_r := LAP_R
var elbow_l := Vector3(0.7, -1.0, -0.4)
var elbow_r := Vector3(-0.7, -1.0, -0.4)
## Where the knees are this frame, in the plush's own space, and where the hands ended up (world), for the log.
var knee_l := Vector3.ZERO
var knee_r := Vector3.ZERO
var hand_world_l := Transform3D.IDENTITY
var hand_world_r := Transform3D.IDENTITY
var knee_world_l := Vector3.ZERO
var knee_world_r := Vector3.ZERO
var head_world := Transform3D.IDENTITY
var lengths := {}
## Things worn on a bone: a BoneAttachment3D does not see the turns this node makes after the clip, so each one is
## placed here, from the bone's pose, every frame.
var riders: Array[Node3D] = []
var rider_bones: Array[StringName] = []
var rider_local: Array[Transform3D] = []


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
	mouth = 0.0
	hug = 0.0
	breath_depth = 1.0


func _process_modification_with_delta(delta: float) -> void:
	time += delta
	var skeleton := get_skeleton()
	if lengths.is_empty():
		_measure(skeleton)
	var beat := time * BEAT / 60.0 * TAU
	var breath := sin(beat * 0.25) * breath_depth
	_lift(skeleton, Vector3(shift.x, (breath * 0.5 + 0.5) * 0.016 * (0.5 + breath_depth) + shift.y, shift.z))
	_turn(skeleton, &"DEF-hips", Vector3(lean, twist, 0.0))
	var i := skeleton.find_bone(&"DEF-head")
	var head_turn := Quaternion.from_euler(Vector3(pitch + breath * 1.2, twist - look_yaw, tilt) * PI / 180.0)
	skeleton.set_bone_pose_rotation(i, skeleton.get_bone_pose_rotation(i) * head_turn)
	_legs(skeleton)
	var rest_l := LAP_L.lerp(knee_l + Vector3(-0.03, 0.06, 0.07), hug)
	var rest_r := LAP_R.lerp(knee_r + Vector3(0.03, 0.06, 0.07), hug)
	_arm(skeleton, "L", hand_l if hug < 0.001 else hand_l.lerp(rest_l, hug), elbow_l, Vector3.UP)
	_arm(skeleton, "R", hand_r if hug < 0.001 else hand_r.lerp(rest_r, hug), elbow_r, Vector3.UP)
	var g := skeleton.global_transform
	head_world = g * skeleton.get_bone_global_pose(i)
	hand_world_l = g * skeleton.get_bone_global_pose(skeleton.find_bone(&"DEF-hand.L"))
	hand_world_r = g * skeleton.get_bone_global_pose(skeleton.find_bone(&"DEF-hand.R"))
	knee_world_l = g * knee_l
	knee_world_r = g * knee_r
	for r in riders.size():
		riders[r].global_transform = g * skeleton.get_bone_global_pose(skeleton.find_bone(rider_bones[r])) * rider_local[r]
	_blink(delta)


func _measure(skeleton: Skeleton3D) -> void:
	for side in ["L", "R"]:
		var upper := skeleton.get_bone_global_rest(skeleton.find_bone("DEF-upper_arm." + side)).origin
		var fore := skeleton.get_bone_global_rest(skeleton.find_bone("DEF-forearm." + side)).origin
		var hand := skeleton.get_bone_global_rest(skeleton.find_bone("DEF-hand." + side)).origin
		lengths[side] = [upper.distance_to(fore) * arm_stretch, fore.distance_to(hand) * arm_stretch]


## Sit on the stool: the thighs go forward and the shins hang. Hugging draws the knees up toward the chest.
func _legs(skeleton: Skeleton3D) -> void:
	for side in ["L", "R"]:
		var s := 1.0 if side == "L" else -1.0
		var thigh_dir := Vector3(THIGH_SIT.x * s, THIGH_SIT.y, THIGH_SIT.z).lerp(Vector3(THIGH_HUG.x * s, THIGH_HUG.y, THIGH_HUG.z), hug)
		var shin_dir := Vector3(SHIN_SIT.x * s, SHIN_SIT.y, SHIN_SIT.z).lerp(Vector3(SHIN_HUG.x * s, SHIN_HUG.y, SHIN_HUG.z), hug)
		_blend_aim(skeleton, "DEF-thigh." + side, thigh_dir, sit)
		_blend_aim(skeleton, "DEF-shin." + side, shin_dir, sit)
		_blend_aim(skeleton, "DEF-foot." + side, Vector3(0.0, -0.5, 1.0), sit)
		var knee := skeleton.get_bone_global_pose(skeleton.find_bone("DEF-shin." + side)).origin
		if side == "L":
			knee_l = knee
		else:
			knee_r = knee


## Two-bone reach: the shoulder stays where the body carries it, the wrist goes to the target, and the elbow
## bends toward `pole`.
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


## Turn a bone toward a direction by `weight` of the way (0 leaves it as the clip has it).
func _blend_aim(skeleton: Skeleton3D, bone: StringName, direction: Vector3, weight: float) -> void:
	var i := skeleton.find_bone(bone)
	var pose := skeleton.get_bone_global_pose(i)
	var turn := Quaternion(pose.basis.orthonormalized().y, direction.normalized())
	pose.basis = Basis(Quaternion.IDENTITY.slerp(turn, weight)) * pose.basis
	skeleton.set_bone_global_pose(i, pose)


## Set a bone's whole frame: Y along the limb, X as close to the hint as that allows.
func _frame(skeleton: Skeleton3D, bone: StringName, along: Vector3, across: Vector3) -> void:
	var i := skeleton.find_bone(bone)
	var pose := skeleton.get_bone_global_pose(i)
	var x := (across - along.normalized() * across.dot(along.normalized())).normalized()
	pose.basis = Basis(x, along.normalized(), x.cross(along.normalized()))
	skeleton.set_bone_global_pose(i, pose)
