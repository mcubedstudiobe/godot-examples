class_name PlushMotion
extends SkeletonModifier3D
## Keeps a plush alive on top of its held pose: it breathes, blinks, and holds a giant mallet in
## both hands. A SkeletonModifier3D only adds to the pose for this frame, so the held pose
## underneath never drifts.
##
## The mallet itself rides a BoneAttachment3D on DEF-head, the bone both arms hang off, so the
## body's lean and rise carry it. lake.gd says where the mallet is (mallet_local, in that bone's
## frame) and how the body leans; this node reaches both paws to the two grips on the handle every
## frame, so the hands stay on the handle through the whole swing. The plush's arms are short
## sticks, so each one stretches a little to reach, like a toy's.
##
## None of this is random: every motion is a function of what lake.gd tells it and of the node's
## own clock, so it keeps breathing while the game is paused and slows with nothing else.

## The mallet's handle grips, in the mallet's own space (the handle runs along +Y from the butt).
const GRIP_UPPER := Vector3(0.0, 0.58, 0.0)
const GRIP_LOWER := Vector3(0.0, 0.22, 0.0)
## The shoulders sit at the sides of the plush's round body, too far apart to meet on a handle.
## Each arm's root is moved this far in (x), up (y) and forward (z) in the head bone's frame.
const SHOULDER_SHIFT := Vector3(0.27, 0.08, 0.2)
## A paw's centre sits this far along the hand bone, so the wrist stops short of the grip.
const PAW_REACH := 0.085
## One arm, shoulder to wrist, in the rest pose.
const ARM_LENGTH := 0.236
const MIN_STRETCH := 0.7
const MAX_STRETCH := 3.6
## The paws are a little smaller than the plush's own, so they close on a handle.
const PAW_SCALE := 0.78
const BEAT := 112.0 ## breaths' tempo, beats per minute

## The plush's shader material, for blinking.
var material: ShaderMaterial
var time := 0.0
var next_blink := 1.7
var blink := 0.0

## Where lake.gd has put the mallet, in the head bone's frame.
var mallet_local := Transform3D.IDENTITY
var holding := true
## Degrees the body leans forward (negative: back), metres it rises, and how hard it strains.
var lean := 0.0
var rise := 0.0
var strain := 0.0
## 0 to 1: the holder sways from side to side with the effort of a haul.
var wobble := 0.0
## Degrees the whole holder turns about the vertical, for a heave.
var twist := 0.0
## 0 to 1: the eyes squeeze shut.
var squint := 0.0


func _process_modification_with_delta(delta: float) -> void:
	time += delta
	var skeleton := get_skeleton()
	var beat := time * BEAT / 60.0 * TAU
	var breath := sin(beat * 0.25)
	var shiver := sin(time * 41.0) * strain
	var sway := sin(time * 8.5) * wobble
	_lift(skeleton, Vector3(sway * 0.012, (breath * 0.5 + 0.5) * 0.014 + rise, 0.0))
	_turn(skeleton, &"DEF-hips", Vector3(0.0, twist + sway * 4.0, shiver * 2.5))
	_turn(skeleton, &"DEF-head", Vector3(lean + breath * 1.6, 0.0, shiver * 3.0 + sway * 5.0))
	if holding:
		_hold_mallet(skeleton)
	_blink(delta)


## Both paws onto the handle.
func _hold_mallet(skeleton: Skeleton3D) -> void:
	var head := skeleton.get_bone_global_pose(skeleton.find_bone(&"DEF-head"))
	var mallet := head * mallet_local
	_reach(skeleton, &"R", mallet * GRIP_UPPER)
	_reach(skeleton, &"L", mallet * GRIP_LOWER)


## One arm: move its root in, aim it straight at the grip and stretch it until the paw is there.
## The arm is straight and its two bones share an axis, so stretching one along its length never
## shears the other.
func _reach(skeleton: Skeleton3D, side: StringName, grip: Vector3) -> void:
	var upper := skeleton.find_bone(&"DEF-upper_arm." + side)
	var hand := skeleton.find_bone(&"DEF-hand." + side)
	var inward := -signf(skeleton.get_bone_rest(upper).origin.x)
	skeleton.set_bone_pose_position(upper, skeleton.get_bone_rest(upper).origin
			+ Vector3(inward * SHOULDER_SHIFT.x, SHOULDER_SHIFT.y, SHOULDER_SHIFT.z))
	skeleton.set_bone_pose_rotation(upper, Quaternion.IDENTITY)
	var stretch := 1.0
	for pass_index in 2:
		skeleton.set_bone_pose_scale(upper, Vector3(1.0, stretch, 1.0))
		skeleton.set_bone_pose_scale(hand, Vector3(PAW_SCALE, PAW_SCALE / stretch, PAW_SCALE))
		var root := skeleton.get_bone_global_pose(upper).origin
		var to := grip - root
		_aim(skeleton, upper, to.normalized())
		var wrist := skeleton.get_bone_global_pose(hand).origin
		var reach := (wrist - skeleton.get_bone_global_pose(upper).origin).length()
		var wanted := maxf(to.length() - PAW_REACH, 0.05)
		stretch = clampf(stretch * wanted / maxf(reach, 0.01), MIN_STRETCH, MAX_STRETCH)
	skeleton.set_bone_pose_scale(upper, Vector3(1.0, stretch, 1.0))
	skeleton.set_bone_pose_scale(hand, Vector3(PAW_SCALE, PAW_SCALE / stretch, PAW_SCALE))
	var root := skeleton.get_bone_global_pose(upper).origin
	_aim(skeleton, upper, (grip - root).normalized())


func _blink(delta: float) -> void:
	next_blink -= delta
	if next_blink <= 0.0:
		blink = 1.0
		next_blink = 2.2 + fmod(time * 7.31, 1.6)
	blink = move_toward(blink, 0.0, delta * 7.0)
	if material != null:
		material.set_shader_parameter(&"blink", maxf(blink, squint))


func _turn(skeleton: Skeleton3D, bone: StringName, degrees: Vector3) -> void:
	var i := skeleton.find_bone(bone)
	var turn := Quaternion.from_euler(degrees * PI / 180.0)
	skeleton.set_bone_pose_rotation(i, skeleton.get_bone_pose_rotation(i) * turn)


func _lift(skeleton: Skeleton3D, offset: Vector3) -> void:
	skeleton.set_bone_pose_position(0, skeleton.get_bone_pose_position(0) + offset)


## Point a bone's own Y axis (the way the limb runs) along a direction in skeleton space.
func _aim(skeleton: Skeleton3D, bone: int, direction: Vector3) -> void:
	var pose := skeleton.get_bone_global_pose(bone)
	pose.basis = Basis(Quaternion(pose.basis.y.normalized(), direction)) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)
