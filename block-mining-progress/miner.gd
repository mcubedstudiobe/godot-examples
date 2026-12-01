class_name Miner
extends Plush
## The miner: a plush in orange canvas overalls and a yellow hard hat with a lamp, holding a pick in its left paw. The pick rides on a
## BoneAttachment3D on the left hand bone, so it goes wherever the paw goes through the swing; the right paw rests on the hip.
## Between taps the miner breathes and blinks; it never dances, and its face stays toward the camera. When a nugget slides to its
## feet it bows to it, picks it up with the right paw and holds it up beside the head, in the light of its lamp.
##
## Poses are written in the plush's own space: +Y up, +Z in front of it, +X to its left, in metres. The pick is described by where
## the paw grips it (`grip`) and which way the shaft points (`shaft`); the head of the pick lies along `bar`, which is
## always the way the head moves as the pick swings (the shaft turned a quarter turn in the swing plane).

## Where the paw grips the shaft when the pick is raised and when the head meets the rock, and which way the shaft points in each.
## The swing turns the shaft from one direction to the other in a single plane, and the paw travels in a small arc round the
## shoulder. The pick is held in the left paw alone, on the side of the body that is away from the camera.
const RAISED_GRIP := Vector3(0.47, 0.9, -0.02)
const RAISED_SHAFT := Vector3(0.2, 0.6, -0.75)
const STRIKE_GRIP := Vector3(0.45, 0.72, 0.2)
const STRIKE_SHAFT := Vector3(0.0, -0.3, 0.95)
## How far a paw's centre is past its wrist.
const PAW_REACH := 0.07
## How long the pick is, from where the paw grips it to the tip of its head: along the shaft and across it.
const SHAFT_ALONG := 0.66
const HEAD_ACROSS := 0.2
## The head is a bar with a point at each end, bending a little back towards the grip: the ends sit this far behind the collar along the shaft.
const HEAD_DROOP := 0.09
## The arms are the plush's own length, stretched no more than this.
const ARM_STRETCH := 1.3
## To pick the nugget up the whole body bows forward and sinks a little, since the arms are short; the head tips back up so the face
## stays to the camera.
const BOW_DEGREES := 30.0
const HEAD_BACK := 18.0
## The other paw rests on the hip, a little further out as the swing goes through.
const HIP_PAW := Vector3(-0.52, 0.42, 0.06)
const HIP_ELBOW := Vector3(-1.0, -0.2, -0.3)
## While the pick is carried at the side: where it hangs, and which way the shaft points.
const CARRY_GRIP := Vector3(0.5, 0.5, 0.1)
const CARRY_SHAFT := Vector3(0.15, -0.9, 0.4)
## Where the lamp's lens sits on the helmet and how high the paw holds the nugget to it.
const LAMP_AT := Vector3(0.0, 1.29, 0.43)
const LIFT_AT := Vector3(-0.52, 0.86, 0.16)
## How fast a pose that is not a swing catches up with its goal (per second).
const POSE_RATE := 12.0
const HELMET := Color("#f6b81c")

## 0 is the pick raised, 1 is the head on the rock.
var swing := 0.0
## 0 has the pick swinging and the right paw on the hip; 1 has the right paw free and the pick carried at the side.
var carry := 0.0
var carry_goal := 0.0
var free_target := HIP_PAW
var free_goal := HIP_PAW
var delight := 0.0
var delight_goal := 0.0
## 0 to 1: the plush sinks and leans forward to reach the floor.
var crouch := 0.0
var crouch_goal := 0.0
var grit := 0.0
var look_toward := 0.0
var pick: Node3D
var tip: Marker3D
var lamp := SpotLight3D.new()
var lamp_lens := MeshInstance3D.new()
var lamp_target := Vector3(1.0, 0.5, 1.0)
var clock := 0.0
## The pick's pose this tick: where the lower paw grips, the shaft, and the head's bar.
var grip_now := RAISED_GRIP
var shaft_now := RAISED_SHAFT.normalized()
var bar_now := Vector3.UP


func _dress() -> void:
	tint.set_shader_parameter(&"rim_colour", Color(0.5, 0.75, 1.0))
	motion.thumb_l = Vector3.UP
	motion.thumb_r = Vector3.UP
	motion.elbow_l = Vector3(0.6, -1.0, -0.3)
	motion.elbow_r = HIP_ELBOW
	motion.arm_stretch = ARM_STRETCH
	_make_pick()
	_make_helmet()
	skeleton.skeleton_updated.connect(aim_lamp)
	reset_pose()


func reset_pose() -> void:
	swing = 0.0
	carry = 0.0
	carry_goal = 0.0
	delight = 0.0
	delight_goal = 0.0
	crouch = 0.0
	crouch_goal = 0.0
	free_target = HIP_PAW
	free_goal = HIP_PAW
	grit = 0.0
	motion.reset()
	motion.arm_stretch = ARM_STRETCH
	motion.look_yaw = look_toward
	mouth_now = Vector3.ZERO
	update_mouth()
	_place_pick()


## The shaft direction and head bar for a swing value: the shaft turns in one plane from the raised direction to the strike one.
static func swing_pose(s: float) -> Array[Vector3]:
	var from := RAISED_SHAFT.normalized()
	var to := STRIKE_SHAFT.normalized()
	var axis := from.cross(to).normalized()
	var angle := from.angle_to(to)
	var shaft := from.rotated(axis, angle * s)
	var bar := axis.cross(shaft)
	var grip := RAISED_GRIP.lerp(STRIKE_GRIP, s)
	return [grip, shaft, bar]


func step(d: float) -> void:
	clock += d
	var k := 1.0 - exp(-POSE_RATE * d)
	carry = lerpf(carry, carry_goal, k)
	free_target = free_target.lerp(free_goal, k)
	delight = lerpf(delight, delight_goal, k)
	crouch = lerpf(crouch, crouch_goal, k)
	motion.shift = Vector3(0.0, -0.12, 0.1) * crouch
	motion.bow = BOW_DEGREES * crouch
	_place_pick()
	motion.look_yaw = look_toward
	motion.lean = lerpf(motion.lean, 5.0 * swing * (1.0 - carry) + 12.0 * carry * (1.0 - delight), k * 2.0)
	motion.pitch = lerpf(motion.pitch, -3.0 * swing * (1.0 - carry) - 2.0 * delight + 6.0 * carry * (1.0 - delight) - HEAD_BACK * crouch, k * 2.0)
	motion.wide = lerpf(motion.wide, delight * 0.35, k)
	motion.tilt = lerpf(motion.tilt, -2.0 * delight, k)
	motion.lid = lerpf(motion.lid, 0.0, k)
	var goal_mouth := Vector3(0.16, 0.034, 0.8) * grit * (1.0 - delight) + Vector3.ZERO * delight
	mouth_now = mouth_now.lerp(goal_mouth, 1.0 - exp(-16.0 * d))
	update_mouth()


## Put the paws where the pick's pose says, and the pick's bar along the paw's own y axis.
func _place_pick() -> void:
	var pose := swing_pose(swing)
	var carried_shaft := CARRY_SHAFT.normalized()
	var carried_bar := carried_shaft.cross(Vector3.RIGHT).normalized()
	grip_now = (pose[0] as Vector3).lerp(CARRY_GRIP, carry)
	shaft_now = (pose[1] as Vector3).slerp(carried_shaft, carry).normalized()
	bar_now = (pose[2] as Vector3).slerp(carried_bar, carry).normalized()
	motion.hand_l = torso(grip_now - bar_now * PAW_REACH)
	motion.thumb_l = torso(shaft_now)
	motion.across_l = torso(bar_now)
	motion.elbow_l = torso(Vector3(0.6, -1.0, -0.3))
	# The other paw: on the hip, nudged out as the swing goes through; or free, to pick the nugget up (`free_target` is in the
	# plush's own space, where the nugget is).
	var hip := torso(HIP_PAW + Vector3(-0.05, 0.03, 0.04) * swing)
	motion.hand_r = hip.lerp(free_target, carry)
	motion.elbow_r = torso(HIP_ELBOW).lerp(Vector3(-0.7, -1.0, -0.5), carry)
	motion.thumb_r = Vector3.UP
	motion.across_r = Vector3.ZERO


## A point or direction written in the torso's frame, in the plush's own space. The shoulders turn with the head, so while the
## head looks towards the camera the arms' poses turn with it.
func torso(v: Vector3) -> Vector3:
	return Basis(Vector3.UP, deg_to_rad(-look_toward)) * v


## Where the head's tip is now in the plush's own space (for placing the rock and checking the strike).
func tip_local() -> Vector3:
	return torso(grip_now + shaft_now * (SHAFT_ALONG - HEAD_DROOP) + bar_now * HEAD_ACROSS)


## The lamp follows the helmet and shines at its target.
func aim_lamp() -> void:
	lamp.global_position = lamp_lens.global_position
	lamp.look_at(lamp_target, Vector3.UP)


func _make_pick() -> void:
	pick = Node3D.new()
	pick.name = "Pick"
	paw_l.add_child(pick)
	# The hand bone's own frame has x along the thumb and y along the forearm. The shaft runs along the bone's x and the head's bar
	# along its y, so the pick's own x is the bone's y, its own y the bone's x, and its own z the bone's -z.
	pick.transform = Transform3D(Basis(Vector3(0.0, 1.0, 0.0), Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0)), Vector3(0.0, PAW_REACH, 0.0))
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("#a8723a")
	wood.roughness = 0.5
	wood.clearcoat_enabled = true
	wood.clearcoat = 0.3
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("#5d6675")
	steel.metallic = 0.9
	steel.roughness = 0.38
	var leather := StandardMaterial3D.new()
	leather.albedo_color = Color("#3b2416")
	leather.roughness = 0.75
	# The shaft: a slim tube with a swell at the butt, from a little below the lower grip up to the head.
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in 21:
		var y := lerpf(-0.2, SHAFT_ALONG, float(i) / 20.0)
		points.append(Vector3(0.0, y, 0.0))
		radii.append(0.03 + 0.014 * smoothstep(-0.05, -0.2, y) + 0.003 * sin(y * 9.0))
	var shaft := MeshInstance3D.new()
	shaft.mesh = Lathe.tube(points, radii, 14)
	shaft.material_override = wood
	pick.add_child(shaft)
	var butt := MeshInstance3D.new()
	var cap := SphereMesh.new()
	cap.radius = 0.036
	cap.height = 0.072
	cap.radial_segments = 14
	cap.rings = 7
	butt.mesh = cap
	butt.material_override = wood
	butt.position = Vector3(0.0, -0.2, 0.0)
	pick.add_child(butt)
	# The paws' leather wraps.
	for y in [0.0]:
		var wrap := MeshInstance3D.new()
		var ring := CylinderMesh.new()
		ring.top_radius = 0.04
		ring.bottom_radius = 0.04
		ring.height = 0.16
		ring.radial_segments = 14
		ring.rings = 1
		wrap.mesh = ring
		wrap.material_override = leather
		wrap.position = Vector3(0.0, y, 0.0)
		pick.add_child(wrap)
	# The head: a curved bar, thick at the middle and drawn out to a point at each end, bending back towards the grip.
	var head_points := PackedVector3Array()
	var head_radii := PackedFloat32Array()
	for i in 25:
		var t := float(i) / 24.0 * 2.0 - 1.0
		head_points.append(Vector3(t * HEAD_ACROSS, SHAFT_ALONG - 0.05 * t * t * t * t - (HEAD_DROOP - 0.05) * t * t, 0.0))
		head_radii.append(maxf(0.052 * (1.0 - pow(absf(t), 2.4)) + 0.004, 0.004))
	var head := MeshInstance3D.new()
	head.mesh = Lathe.tube(head_points, head_radii, 12)
	head.material_override = steel
	pick.add_child(head)
	var collar := MeshInstance3D.new()
	var block := SphereMesh.new()
	block.radius = 0.075
	block.height = 0.15
	block.radial_segments = 16
	block.rings = 8
	collar.mesh = block
	collar.material_override = steel
	collar.position = Vector3(0.0, SHAFT_ALONG - 0.0, 0.0)
	collar.scale = Vector3(1.0, 0.8, 0.8)
	pick.add_child(collar)
	tip = Marker3D.new()
	tip.name = "Tip"
	tip.position = Vector3(HEAD_ACROSS, SHAFT_ALONG - HEAD_DROOP, 0.0)
	pick.add_child(tip)
	for part: Node in pick.get_children():
		if part is GeometryInstance3D:
			(part as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## The hard hat: a glossy dome with a ridge, a short front peak and a lamp on the front, riding on the head bone. The lamp's light
## is a spot that follows it (see `aim_lamp`).
func _make_helmet() -> void:
	var hat := Node3D.new()
	var shell := StandardMaterial3D.new()
	shell.albedo_color = HELMET
	shell.roughness = 0.3
	shell.clearcoat_enabled = true
	shell.clearcoat = 0.7
	shell.clearcoat_roughness = 0.15
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("#2d3138")
	dark.roughness = 0.45
	dark.metallic = 0.6
	var dome_profile := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.43, 0.0), Vector2(0.455, 0.03), Vector2(0.44, 0.075), Vector2(0.4, 0.16), Vector2(0.32, 0.24),
		Vector2(0.2, 0.285), Vector2(0.0, 0.3),
	])
	var dome := MeshInstance3D.new()
	dome.mesh = Lathe.mesh(dome_profile, 40, true)
	dome.material_override = shell
	hat.add_child(dome)
	# The brim: a thin ring, wider at the front like a peak.
	var brim_profile := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.46, 0.0), Vector2(0.52, 0.012), Vector2(0.53, 0.03), Vector2(0.47, 0.034), Vector2(0.0, 0.034)])
	var brim := MeshInstance3D.new()
	brim.mesh = Lathe.mesh(brim_profile, 40, true)
	brim.material_override = shell
	brim.scale = Vector3(1.0, 1.0, 1.0)
	brim.position = Vector3(0.0, 0.0, 0.03)
	hat.add_child(brim)
	# A ridge over the top, front to back.
	var ridge_points := PackedVector3Array()
	var ridge_radii := PackedFloat32Array()
	for i in 17:
		var t := float(i) / 16.0 * 2.0 - 1.0
		var a := t * PI * 0.5 * 0.92
		ridge_points.append(Vector3(0.0, 0.3 * cos(a) * 1.0 + 0.012, 0.42 * sin(a)))
		ridge_radii.append(0.028 * (1.0 - 0.25 * absf(t)))
	var ridge := MeshInstance3D.new()
	ridge.mesh = Lathe.tube(ridge_points, ridge_radii, 10)
	ridge.material_override = shell
	hat.add_child(ridge)
	# The lamp: a dark housing on the front with a lens that glows.
	var housing := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 0.055
	tube.bottom_radius = 0.065
	tube.height = 0.09
	tube.radial_segments = 20
	tube.rings = 1
	housing.mesh = tube
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color("#c9871a")
	brass.metallic = 0.5
	brass.roughness = 0.35
	housing.material_override = brass
	housing.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	housing.position = Vector3(0.0, 0.19, 0.43)
	hat.add_child(housing)
	var lens_mesh := CylinderMesh.new()
	lens_mesh.top_radius = 0.043
	lens_mesh.bottom_radius = 0.043
	lens_mesh.height = 0.01
	lens_mesh.radial_segments = 20
	lens_mesh.rings = 1
	lamp_lens.mesh = lens_mesh
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("#ffcf5a")
	glass.emission_enabled = true
	glass.emission = Color("#ffb83a")
	glass.emission_energy_multiplier = 1.3
	lamp_lens.material_override = glass
	lamp_lens.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	lamp_lens.position = Vector3(0.0, 0.19, 0.478)
	lamp_lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hat.add_child(lamp_lens)
	# A reflective band round the base.
	var band := MeshInstance3D.new()
	var ring := CylinderMesh.new()
	ring.top_radius = 0.452
	ring.bottom_radius = 0.456
	ring.height = 0.03
	ring.radial_segments = 40
	ring.rings = 1
	band.mesh = ring
	var strip := StandardMaterial3D.new()
	strip.albedo_color = Color("#e9f0d2")
	strip.roughness = 0.4
	band.material_override = strip
	band.position = Vector3(0.0, 0.07, 0.0)
	hat.add_child(band)
	for part: Node in hat.get_children():
		if part is GeometryInstance3D:
			(part as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(hat)
	hat.position = Vector3(0.0, 1.0, -0.04)
	hat.rotation_degrees = Vector3(-4.0, 0.0, 0.0)
	motion.follow(&"DEF-head", hat)
	# The lamp's light.
	lamp.light_color = Color(1.0, 0.93, 0.78)
	lamp.light_energy = 1.6
	lamp.spot_range = 5.0
	lamp.spot_angle = 26.0
	lamp.spot_angle_attenuation = 0.8
	lamp.shadow_enabled = false
	lamp.top_level = true
	add_child(lamp)
