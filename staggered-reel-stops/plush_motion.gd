class_name PlushMotion
extends SkeletonModifier3D
## Keeps the plush alive on top of its clip: it breathes and blinks all the time, and it puts each hand where the
## range's work wants it. A SkeletonModifier3D only adds to the pose for this frame, so nothing drifts.
##
## The archer and peeker code set numbers and hand targets; this node turns them into bones every frame. Targets are in the plush's own space: +Y up, +Z in front of it, +X to its left, in metres.
##
##   look_yaw, pitch, tilt   the head turns toward the camera, nods and tips, in degrees
##   lean                    the body leans forward (positive) from the hips, in degrees
##   roll                    the body leans sideways from the hips, in degrees
##   twist                   the hips turn about the vertical, in degrees
##   shift                   the body moves (x, y, z) in metres: a lunge, a sway, a recoil
##   wide, lid               eyes opened wide, or held half shut
##   hand_l, hand_r          where each hand's wrist should be; elbow_l, elbow_r say which way each elbow bends
##   strain                  0 to 1: how hard the plush is working. The body wobbles and the hands tremble on this
##                           node's own clock, so the strain keeps going when the game is held
##   ignores_time_scale      while Engine.time_scale slows the world, this node divides it back out of its delta, so only
##                           the world slows and the plush keeps moving at full speed (the archer does not use it: the
##                           hit-stop holds everyone)

const BEAT := 104.0 ## breaths' tempo, beats per minute
## The strain wobble: how many times a second the body rocks side to side, how many degrees, and the faster tremble.
const WOBBLE_HZ := 2.4
const WOBBLE_DEGREES := 3.2
const TREMBLE_HZ := 9.0
const TREMBLE_METRES := 0.008
## The arm stretch for a normal reach (the arms are short stumps, so each arm bone is stretched along its length).
const REACH_STRETCH := 1.6

## The plush's shader material, for blinking and the eyes.
var material: ShaderMaterial
var time := 0.0
## True: this plush keeps full speed through a slowed world (see `_process_modification_with_delta`).
var ignores_time_scale := false
## Engine.time_scale as this frame began.
var frame_scale := 1.0
## How many seconds of its own clock this node advanced on the last frame (logged by the capture driver).
var last_step := 0.0
var next_blink := 1.9
var blink := 0.0

var look_yaw := 0.0
var pitch := 0.0
var tilt := 0.0
var lean := 0.0
var roll := 0.0
var twist := 0.0
var shift := Vector3.ZERO
var wide := 0.0
var lid := 0.0
## 0 to 1: how deep the breaths are (a long, slow breather is 1).
var breath_depth := 1.0
## The plush's arms are short stumps, so each arm bone is stretched this much along its length to let a glove reach.
var arm_stretch := REACH_STRETCH
var hand_l := Vector3(0.38, 0.62, 0.2)
var hand_r := Vector3(-0.38, 0.62, 0.2)
var elbow_l := Vector3(0.6, -1.0, -0.2)
var elbow_r := Vector3(-0.6, -1.0, -0.2)
## Which way each glove's thumb points, in the plush's own space.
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
## A rider that keeps its own orientation instead of turning with the bone: node -> [basis in the plush's space, offset in the plush's
## space]. It still follows the bone's position, so a cookie in a paw stays a cookie facing the camera however the arm bends.
var uprights := {}
## The upper arm and forearm lengths in the rest pose, before `arm_stretch`.
var lengths := {}
## 0 to 1: how hard the plush is working. It sets how far the body wobbles and the hands tremble, in `_wobble()`.
var strain := 0.0


## Make `node` ride on a bone. Its transform now, in the plush's own space in the rest pose, is where it sits on the bone.
func follow(bone: StringName, node: Node3D) -> void:
	var skeleton := get_skeleton()
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone(bone))
	riders.append(node)
	rider_bones.append(bone)
	rider_local.append(rest.affine_inverse() * node.transform)
	node.top_level = true


## Keep a rider facing the way `basis` says (in the plush's own space), and nudge it by `offset` from the bone.
func keep_upright(node: Node3D, basis: Basis, offset := Vector3.ZERO) -> void:
	uprights[node] = [basis, offset]


## Stop carrying `node` on a bone: it keeps the transform it has now and moves by itself from here on.
func unfollow(node: Node3D) -> void:
	var i := riders.find(node)
	if i >= 0:
		riders.remove_at(i)
		rider_bones.remove_at(i)
		rider_local.remove_at(i)


func reset() -> void:
	strain = 0.0
	arm_stretch = REACH_STRETCH
	look_yaw = 0.0
	pitch = 0.0
	tilt = 0.0
	lean = 0.0
	roll = 0.0
	twist = 0.0
	shift = Vector3.ZERO
	wide = 0.0
	lid = 0.0
	breath_depth = 1.0


func _init() -> void:
	# Run first each frame, so the scale below is the one this frame's delta was made with.
	process_priority = -1000


func _process(_delta: float) -> void:
	frame_scale = Engine.time_scale


func _process_modification_with_delta(delta: float) -> void:
	# Engine.time_scale has already shrunk `delta`. A plush that ignores it divides the scale back out. The scale is the one the
	# frame began with: the lesson may change Engine.time_scale during the frame, and that applies from the next frame's delta.
	if ignores_time_scale:
		delta /= maxf(frame_scale, 0.001)
	last_step = delta
	time += delta
	var skeleton := get_skeleton()
	if lengths.is_empty():
		_measure(skeleton)
	var beat := time * BEAT / 60.0 * TAU
	var breath := sin(beat * 0.25) * breath_depth
	var rock := _wobble()
	# The body: a slow breath at rest, and the range's own shifts on top.
	_lift(skeleton, Vector3(shift.x + rock.x * 0.004, (breath * 0.5 + 0.5) * 0.016 * (0.5 + breath_depth) + shift.y + absf(rock.x) * 0.004, shift.z))
	_turn(skeleton, &"DEF-hips", Vector3(lean + rock.y * 0.5, twist + rock.x * 0.6, roll + rock.x * 0.8))
	var i := skeleton.find_bone(&"DEF-head")
	var head_turn := Quaternion.from_euler(Vector3(pitch + breath * 1.2 + rock.y, twist - look_yaw, tilt + rock.x * 0.7) * PI / 180.0)
	skeleton.set_bone_pose_rotation(i, skeleton.get_bone_pose_rotation(i) * head_turn)
	var tremble := Vector3(sin(time * TAU * TREMBLE_HZ), sin(time * TAU * TREMBLE_HZ * 1.37 + 1.0), 0.0) * strain * TREMBLE_METRES
	_arm(skeleton, "L", hand_l + tremble, elbow_l, thumb_l)
	_arm(skeleton, "R", hand_r + tremble, elbow_r, thumb_r)
	head_world = skeleton.global_transform * skeleton.get_bone_global_pose(i)
	hand_world_l = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(&"DEF-hand.L"))
	hand_world_r = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(&"DEF-hand.R"))
	for r in riders.size():
		var placed := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(rider_bones[r])) * rider_local[r]
		if uprights.has(riders[r]):
			var keep: Array = uprights[riders[r]]
			placed.basis = skeleton.global_transform.basis * (keep[0] as Basis)
			placed.origin += skeleton.global_transform.basis * (keep[1] as Vector3)
		riders[r].global_transform = placed
	_blink(delta)


## The lengths of the upper arm and the forearm, taken from the rest pose.
func _measure(skeleton: Skeleton3D) -> void:
	for side in ["L", "R"]:
		var upper := skeleton.get_bone_global_rest(skeleton.find_bone("DEF-upper_arm." + side)).origin
		var fore := skeleton.get_bone_global_rest(skeleton.find_bone("DEF-forearm." + side)).origin
		var hand := skeleton.get_bone_global_rest(skeleton.find_bone("DEF-hand." + side)).origin
		lengths[side] = [upper.distance_to(fore), fore.distance_to(hand)]


## Two-bone reach: the shoulder stays where the body carries it, the wrist goes to the target, and the elbow
## bends toward `pole`. The glove's thumb follows `thumb`.
func _arm(skeleton: Skeleton3D, side: String, target: Vector3, pole: Vector3, thumb: Vector3) -> void:
	var upper_bone := skeleton.find_bone("DEF-upper_arm." + side)
	var shoulder := skeleton.get_bone_global_pose(upper_bone).origin
	var l1: float = lengths[side][0] * arm_stretch
	var l2: float = lengths[side][1] * arm_stretch
	var reach := target - shoulder
	var dist := clampf(reach.length(), absf(l1 - l2) + 0.002, (l1 + l2) * 0.999)
	var along := reach.normalized()
	var a := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(l1 * l1 - a * a, 0.0))
	var bend := (pole - along * pole.dot(along)).normalized()
	var elbow := shoulder + along * a + bend * h
	var wrist := shoulder + along * dist
	_aim(skeleton, "DEF-upper_arm." + side, elbow - shoulder, shoulder)
	_aim(skeleton, "DEF-forearm." + side, wrist - elbow, elbow)
	_frame(skeleton, "DEF-hand." + side, wrist - elbow, thumb, wrist)


## The strain wobble for this frame: x rocks the body side to side (degrees), y nods it. Both are zero at rest and grow
## with `strain`, on this node's own clock.
func _wobble() -> Vector2:
	var rocking := sin(time * TAU * WOBBLE_HZ)
	var nodding := sin(time * TAU * WOBBLE_HZ * 1.9 + 0.8)
	return Vector2(rocking, nodding * 0.6) * strain * WOBBLE_DEGREES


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


## Point a bone's own Y axis (the way the limb runs) along a direction in skeleton space and put its joint at `origin`. The
## limb is stretched by moving the joints apart, never by scaling the bones: a scaled bone would skew the shading of the mesh.
func _aim(skeleton: Skeleton3D, bone: StringName, direction: Vector3, origin: Vector3) -> void:
	var i := skeleton.find_bone(bone)
	var pose := skeleton.get_bone_global_pose(i)
	pose.basis = Basis(Quaternion(pose.basis.orthonormalized().y, direction.normalized())) * pose.basis.orthonormalized()
	pose.origin = origin
	skeleton.set_bone_global_pose(i, pose)


## Set a bone's whole frame: Y along the limb, X as close to the hint as that allows, the joint at `origin`.
func _frame(skeleton: Skeleton3D, bone: StringName, along: Vector3, across: Vector3, origin: Vector3) -> void:
	var i := skeleton.find_bone(bone)
	var pose := skeleton.get_bone_global_pose(i)
	var x := (across - along.normalized() * across.dot(along.normalized())).normalized()
	pose.basis = Basis(x, along.normalized(), x.cross(along.normalized()))
	pose.origin = origin
	skeleton.set_bone_global_pose(i, pose)
