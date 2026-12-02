class_name Farmer
extends Plush
## The farmer: a plush in a straw hat, blue dungarees and a spotted neckerchief. It stands behind a pumpkin on the pad with its paws on the pumpkin's
## rim, rocks back, shoves, lets the pumpkin go, and watches it roll. It breathes and blinks, grits its teeth on the shove and grins when the pumpkin is
## away, and it never dances. Its face stays toward the camera through every move.
##
## Poses are written in the plush's own space: +Y up, +Z in front of it, +X to its left, in metres.

const SCALE := 1.0
## How far it is turned from facing down the lane, toward the camera, in degrees.
const TURN := 52.0
## The speed it gives the pumpkin with its shove, in metres per second.
const PUSH_SPEED := 4.3
const WINDUP_SECONDS := 0.32
const SHOVE_SECONDS := 0.28
const FOLLOW_SECONDS := 0.5
## How far it leans forward from the hips, in degrees, waiting at the pumpkin and in the shove.
const LEAN_READY := 8.0
const LEAN_WINDUP := -4.0
const LEAN_SHOVE := 22.0
## How far apart its two paws are on the pumpkin's rim (along the rim), and how far above the pumpkin's middle.
const HAND_SPREAD := 0.34
const HAND_LIFT := 0.02
## How fast the pose catches up with its goal, per second.
const POSE_RATE := 11.0
const REST_L := Vector3(0.5, 0.2, 0.06)
const REST_R := Vector3(-0.5, 0.2, 0.06)

var pumpkin: Pumpkin
## ready, windup, shove, follow or watch.
var phase := &"ready"
var elapsed := 0.0
var shoved := false
var clock := 0.0
var grin := 0.0
var hands_on := 1.0
var shoved_at_tick := -1
var tick := 0


func _dress() -> void:
	scale = Vector3.ONE * SCALE
	tint.set_shader_parameter(&"outfit", 1)
	tint.set_shader_parameter(&"rim_colour", Vector3(1.0, 0.85, 0.6))
	tint.set_shader_parameter(&"rim_strength", 0.35)
	motion.arm_stretch = 1.5
	motion.elbow_l = Vector3(0.9, -0.6, -0.5)
	motion.elbow_r = Vector3(-0.9, -0.6, -0.5)
	_make_hat()
	reset_pose()


func reset_pose() -> void:
	phase = &"ready"
	elapsed = 0.0
	shoved = false
	clock = 0.0
	grin = 0.0
	hands_on = 1.0
	shoved_at_tick = -1
	tick = 0
	motion.reset()
	motion.arm_stretch = 1.5
	mouth_now = Vector3(0.12, 0.012, 1.0)
	update_mouth()


## Stand at this pumpkin with both paws on the back of it, ready to shove.
func hold(target: Pumpkin) -> void:
	pumpkin = target
	reset_pose()


func push() -> void:
	if pumpkin != null and phase == &"ready":
		phase = &"windup"
		elapsed = 0.0


func step(delta: float) -> void:
	tick += 1
	clock += delta
	elapsed += delta
	var k := 1.0 - exp(-POSE_RATE * delta)
	var lean_goal := LEAN_READY
	var strain_goal := 0.0
	var hands_goal := 1.0
	match phase:
		&"windup":
			lean_goal = LEAN_WINDUP
			if elapsed >= WINDUP_SECONDS:
				phase = &"shove"
				elapsed = 0.0
		&"shove":
			lean_goal = LEAN_SHOVE
			strain_goal = 0.6
			if not shoved:
				shoved = true
				shoved_at_tick = tick
				pumpkin.apply_central_impulse(Vector3.RIGHT * PUSH_SPEED * pumpkin.mass)
			if elapsed >= SHOVE_SECONDS:
				phase = &"follow"
				elapsed = 0.0
		&"follow":
			lean_goal = LEAN_SHOVE * 0.5
			hands_goal = 0.0
			if elapsed >= FOLLOW_SECONDS:
				phase = &"watch"
				elapsed = 0.0
		&"watch":
			lean_goal = 3.0
			hands_goal = 0.0
	hands_on = lerpf(hands_on, hands_goal, 1.0 - exp(-(7.0 if phase == &"follow" else POSE_RATE) * delta))
	_place_paws()
	motion.lean = lerpf(motion.lean, lean_goal, k)
	motion.strain = lerpf(motion.strain, strain_goal, k)
	motion.pitch = lerpf(motion.pitch, -6.0 + 0.0 * grin, k)
	var pleased := 1.0 if phase == &"watch" else 0.0
	grin = lerpf(grin, pleased, 1.0 - exp(-5.0 * delta))
	motion.wide = lerpf(motion.wide, 0.2 + 0.35 * grin, k)
	var shove_face := Vector3(0.24, 0.03, 0.0) if phase == &"shove" else Vector3(0.12, 0.012, 1.0)
	var smile := Vector3(0.3, 0.1, 1.0)
	mouth_now = mouth_now.lerp(shove_face.lerp(smile, grin), 1.0 - exp(-14.0 * delta))
	update_mouth()


## Both paws on the pumpkin's back rim, a hand-width either side of its middle, or down at its sides when it has let go.
func _place_paws() -> void:
	var rim := Vector3.ZERO
	if pumpkin != null:
		rim = pumpkin.global_position + Vector3(-pumpkin.rim_reach(), HAND_LIFT, 0.0)
	var left := to_local(rim + Vector3(0.0, 0.0, -HAND_SPREAD * 0.5))
	var right := to_local(rim + Vector3(0.0, 0.0, HAND_SPREAD * 0.5))
	motion.hand_l = REST_L.lerp(left, hands_on)
	motion.hand_r = REST_R.lerp(right, hands_on)
	var flat := Vector3(0.0, 0.0, 1.0)
	motion.across_l = flat * hands_on if hands_on > 0.3 else Vector3.ZERO
	motion.across_r = flat * hands_on if hands_on > 0.3 else Vector3.ZERO
	motion.thumb_l = Vector3(0.0, 1.0, 0.0)
	motion.thumb_r = Vector3(0.0, 1.0, 0.0)


## The straw sun hat: a wide brim, a soft crown and a red band, riding on the head bone.
func _make_hat() -> void:
	var hat := Node3D.new()
	var straw := StandardMaterial3D.new()
	straw.albedo_color = Color("#f6cf62")
	straw.emission_enabled = true
	straw.emission = Color("#8a6a1a")
	straw.emission_energy_multiplier = 0.35
	straw.roughness = 0.85
	var band := StandardMaterial3D.new()
	band.albedo_color = Color("#c52a24")
	band.roughness = 0.7
	var brim_profile := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.4, 0.0), Vector2(0.52, 0.03), Vector2(0.535, 0.055), Vector2(0.4, 0.05), Vector2(0.0, 0.05),
	])
	var brim := MeshInstance3D.new()
	brim.mesh = Lathe.mesh(brim_profile, 40, true)
	brim.material_override = straw
	hat.add_child(brim)
	var crown_profile := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.27, 0.0), Vector2(0.285, 0.07), Vector2(0.27, 0.15), Vector2(0.22, 0.2), Vector2(0.0, 0.215),
	])
	var crown := MeshInstance3D.new()
	crown.mesh = Lathe.mesh(crown_profile, 32, true)
	crown.material_override = straw
	crown.position = Vector3(0.0, 0.025, 0.0)
	hat.add_child(crown)
	var ribbon := MeshInstance3D.new()
	var ring := CylinderMesh.new()
	ring.top_radius = 0.292
	ring.bottom_radius = 0.292
	ring.height = 0.055
	ring.radial_segments = 32
	ring.rings = 1
	ribbon.mesh = ring
	ribbon.material_override = band
	ribbon.position = Vector3(0.0, 0.07, 0.0)
	hat.add_child(ribbon)
	add_child(hat)
	hat.position = Vector3(0.0, 1.13, -0.03)
	hat.rotation_degrees = Vector3(-9.0, 0.0, 5.0)
	motion.follow(&"DEF-head", hat)
