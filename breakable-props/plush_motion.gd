class_name PlushMotion
extends SkeletonModifier3D
## Keeps the plush alive on top of its clip: it breathes and blinks all the time, holds a bat in its right
## hand and swings it. A SkeletonModifier3D only adds to the pose for this frame, so nothing drifts.
##
## The swing is procedural: smash.gd says how many seconds of it have passed and this node turns that into
## arm bones every frame, so a hold in the game holds the bat mid-swing while the plush keeps breathing.
##
##   look_yaw, pitch, tilt   the head turns toward the camera, nods and tips, in degrees
##   lean                    the body leans forward (positive) from the hips, in degrees
##   wide, lid               eyes opened wide, or held half shut
##   eager                   0 to 1: the greedy look between swings, a shimmy of the bat and the shoulders

const BEAT := 112.0 ## breaths' tempo, beats per minute

## The swing is a list of keys: [seconds, alpha, beta, lunge, lift, twist, ease]. The bat points alpha
## degrees from straight up towards the front (90 is level) and beta degrees from straight ahead towards the
## plush's left. lunge slides the body forward and lift raises it, both in metres. twist turns the hips about
## the vertical, in degrees. ease shapes the way in from the previous key: above 1 starts slowly and ends
## fast. The third key is the contact: the bat is on the prop and smash.gd resolves the hit.
const SWING := [
	[0.0, 22.0, -26.0, 0.0, 0.0, 0.0, 1.0],
	[0.34, 58.0, -112.0, -0.08, 0.02, -34.0, 0.5],
	[0.5, 92.0, 38.0, 0.12, 0.0, 14.0, 3.2],
	[0.7, 74.0, 112.0, 0.16, 0.0, 34.0, 0.45],
	[1.35, 22.0, -26.0, 0.0, 0.0, 0.0, -2.0],
]
const HANDLE_GUARD := Vector2(22.0, -26.0)

## The plush's shader material, for blinking and the eyes.
var material: ShaderMaterial
var time := 0.0
var next_blink := 1.9
var blink := 0.0

var look_yaw := 0.0
var pitch := 0.0
var tilt := 0.0
var lean := 0.0
var wide := 0.0
var lid := 0.0
var eager := 0.0
## Seconds of the swing that have run (negative for none).
var swing_time := -1.0
## The head bone in world space as it is after this modifier has turned it. Something worn on the head
## follows this, because a BoneAttachment3D does not see the turn.
var head_world := Transform3D.IDENTITY
## The right hand bone in world space as the swing leaves it: the bat's BoneAttachment3D follows the same bone.
var hand_world := Transform3D.IDENTITY
var riders: Array[Node3D] = []
var rider_local: Array[Transform3D] = []


## Make `node` ride on the head, at the transform it has now in the head's space.
func follow_head(node: Node3D) -> void:
	riders.append(node)
	rider_local.append(node.transform)
	node.top_level = true


## Seconds into the swing at which the bat meets the prop.
static func contact_time() -> float:
	return SWING[2][0]


## Seconds the swing takes from the first move to the guard again.
static func duration() -> float:
	return SWING[-1][0]


## Which way the bat points, in the plush's own space, for these angles in radians.
static func handle_direction(alpha: float, beta: float) -> Vector3:
	return Vector3(0.0, cos(alpha), sin(alpha)).rotated(Vector3.UP, beta)


func reset() -> void:
	look_yaw = 0.0
	pitch = 0.0
	tilt = 0.0
	lean = 0.0
	wide = 0.0
	lid = 0.0
	eager = 0.0
	swing_time = -1.0


func _process_modification_with_delta(delta: float) -> void:
	time += delta
	var skeleton := get_skeleton()
	var beat := time * BEAT / 60.0 * TAU
	var breath := sin(beat * 0.25)
	var shimmy := sin(time * 9.0) * eager
	var alpha := HANDLE_GUARD.x + breath * 1.5 + shimmy * 3.0
	var beta := HANDLE_GUARD.y + shimmy * 4.0
	var lunge := 0.0
	var lift := 0.0
	var twist := 0.0
	if swing_time >= 0.0:
		var key := _sample(SWING, swing_time)
		alpha = key[0]
		beta = key[1]
		lunge = key[2]
		lift = key[3]
		twist = key[4]
	# The body: a slow breath at rest, and the hips driving the swing.
	_lift(skeleton, Vector3(0.0, (breath * 0.5 + 0.5) * 0.016 + lift, lunge))
	_turn(skeleton, &"DEF-hips", Vector3(lean + eager * 3.0 * (0.5 + 0.5 * sin(time * 4.5)), twist, 0.0))
	var i := skeleton.find_bone(&"DEF-head")
	var head_turn := Quaternion.from_euler(Vector3(pitch + breath * 1.2 + lunge * 14.0, -look_yaw - twist * 0.4, tilt) * PI / 180.0)
	skeleton.set_bone_pose_rotation(i, skeleton.get_bone_pose_rotation(i) * head_turn)
	_bat_arm(skeleton, deg_to_rad(alpha), deg_to_rad(beta))
	_off_arm(skeleton, breath)
	head_world = skeleton.global_transform * skeleton.get_bone_global_pose(i)
	hand_world = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(&"DEF-hand.R"))
	for r in riders.size():
		riders[r].global_transform = head_world * rider_local[r]
	_blink(delta)


## The bat arm. The handle direction comes first; the forearm is turned square to it so the handle crosses
## the paw, and the upper arm bends to meet the forearm.
func _bat_arm(skeleton: Skeleton3D, alpha: float, beta: float) -> void:
	var handle := handle_direction(alpha, beta)
	var right := Vector3.LEFT
	var forearm := (handle.cross(right) + Vector3(0.0, 0.0, 0.25))
	forearm = (forearm - handle * forearm.dot(handle)).normalized()
	var upper := (Vector3(-0.75, -0.7, 0.0) + forearm * 0.7).normalized()
	_aim(skeleton, &"DEF-upper_arm.R", upper)
	_aim(skeleton, &"DEF-forearm.R", forearm)
	_frame(skeleton, &"DEF-hand.R", forearm, handle)


## The other arm: a fist bent up in front of the chest, breathing with the plush.
func _off_arm(skeleton: Skeleton3D, breath: float) -> void:
	var upper := Vector3(0.55, -0.55, 0.45).normalized()
	var forearm := Vector3(-0.25, 0.45 + breath * 0.03, 0.85).normalized()
	_aim(skeleton, &"DEF-upper_arm.L", upper)
	_aim(skeleton, &"DEF-forearm.L", forearm)
	_frame(skeleton, &"DEF-hand.L", forearm, Vector3.RIGHT)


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


## The values between two keys of a swing at this time, eased.
static func _sample(keys: Array, at: float) -> Array:
	var last: Array = keys[-1]
	if at >= last[0]:
		return last.slice(1, 6)
	for i in range(1, keys.size()):
		var to: Array = keys[i]
		if at <= to[0]:
			var from: Array = keys[i - 1]
			var along := ease(inverse_lerp(from[0], to[0], at), to[6])
			var out := []
			for k in range(1, 6):
				out.append(lerpf(from[k], to[k], along))
			return out
	return last.slice(1, 6)


func _turn(skeleton: Skeleton3D, bone: StringName, degrees: Vector3) -> void:
	var i := skeleton.find_bone(bone)
	var turn := Quaternion.from_euler(degrees * PI / 180.0)
	skeleton.set_bone_pose_rotation(i, skeleton.get_bone_pose_rotation(i) * turn)


func _lift(skeleton: Skeleton3D, offset: Vector3) -> void:
	skeleton.set_bone_pose_position(0, skeleton.get_bone_pose_position(0) + offset)


## Point a bone's own Y axis (the way the limb runs) along a direction in skeleton space.
func _aim(skeleton: Skeleton3D, bone: StringName, direction: Vector3) -> void:
	var i := skeleton.find_bone(bone)
	var pose := skeleton.get_bone_global_pose(i)
	pose.basis = Basis(Quaternion(pose.basis.y.normalized(), direction)) * pose.basis
	skeleton.set_bone_global_pose(i, pose)


## Set a bone's whole frame: Y along the limb, X as close to the hint as that allows.
func _frame(skeleton: Skeleton3D, bone: StringName, along: Vector3, across: Vector3) -> void:
	var i := skeleton.find_bone(bone)
	var pose := skeleton.get_bone_global_pose(i)
	var x := (across - along * across.dot(along)).normalized()
	pose.basis = Basis(x, along, x.cross(along))
	skeleton.set_bone_global_pose(i, pose)
