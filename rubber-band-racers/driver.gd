class_name Driver
extends Plush
## A plush racer sitting in a soapbox cart. It breathes and blinks like every plush, holds the steering rope in both paws,
## and shows how the race is going: it leans forward in its seat when it is trailing, glances back over its shoulder when it
## is far ahead, and keeps its face toward the camera the rest of the time. Nobody dances.

const PAWS_L := Vector3(0.3, 0.44, 0.4)
const PAWS_R := Vector3(-0.3, 0.44, 0.4)
const POSE_RATE := 6.0
## How far the head may turn from straight ahead, in degrees.
const MAX_TURN := 78.0

var colour := Color.WHITE
var goal_lean := 0.0
var goal_yaw := 0.0
var goal_lid := 0.0
var goal_wide := 0.0
var goal_pitch := 0.0
var goal_mouth := Vector3.ZERO
var grip := 0.0


func _dress() -> void:
	tint.set_shader_parameter(&"outfit", 0)
	motion.thumb_l = Vector3.UP
	motion.thumb_r = Vector3.UP
	motion.elbow_l = Vector3(0.6, -1.0, -0.2)
	motion.elbow_r = Vector3(-0.6, -1.0, -0.2)
	motion.arm_stretch = 1.6
	motion.hand_l = PAWS_L
	motion.hand_r = PAWS_R
	motion.strain = 0.05


## Paint the plush and give it a helmet and a neckerchief in the racer's colour.
func dress_as(c: Color) -> void:
	colour = c
	tint.set_shader_parameter(&"dye", Color(c.r * 1.5, c.g * 1.5, c.b * 1.5))
	tint.set_shader_parameter(&"dye_amount", 0.8)
	var helmet := Node3D.new()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = c
	paint.roughness = 0.32
	paint.metallic = 0.1
	var stripe := StandardMaterial3D.new()
	stripe.albedo_color = Color("#fff6e0")
	stripe.roughness = 0.4
	var profile := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.31, 0.0), Vector2(0.36, 0.035), Vector2(0.355, 0.09), Vector2(0.32, 0.16),
		Vector2(0.25, 0.225), Vector2(0.14, 0.26), Vector2(0.0, 0.272),
	])
	var shell := MeshInstance3D.new()
	shell.mesh = Lathe.mesh(profile, 36, true)
	shell.material_override = paint
	helmet.add_child(shell)
	var band := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.07, 0.012, 0.56)
	band.mesh = box
	band.material_override = stripe
	band.position = Vector3(0.0, 0.265, 0.0)
	helmet.add_child(band)
	var visor := MeshInstance3D.new()
	var lip := BoxMesh.new()
	lip.size = Vector3(0.5, 0.025, 0.16)
	visor.mesh = lip
	visor.material_override = paint
	visor.position = Vector3(0.0, 0.07, 0.34)
	visor.rotation_degrees = Vector3(-10.0, 0.0, 0.0)
	helmet.add_child(visor)
	add_child(helmet)
	helmet.position = Vector3(0.0, 1.0, -0.01)
	helmet.rotation_degrees = Vector3(-4.0, 0.0, 0.0)
	motion.follow(&"DEF-head", helmet)


## Aim the head at a world point, as a turn from straight ahead.
func look_at_point(target: Vector3) -> void:
	var to := target - global_position
	to.y = 0.0
	if to.length() < 0.05:
		return
	var ahead := global_transform.basis.z
	ahead.y = 0.0
	var angle := rad_to_deg(ahead.normalized().signed_angle_to(to.normalized(), Vector3.UP))
	goal_yaw = clampf(-angle, -MAX_TURN, MAX_TURN)


func step(d: float) -> void:
	var k := 1.0 - exp(-POSE_RATE * d)
	motion.look_yaw = lerpf(motion.look_yaw, goal_yaw, k)
	motion.lean = lerpf(motion.lean, goal_lean, k)
	motion.pitch = lerpf(motion.pitch, goal_pitch, k)
	motion.lid = lerpf(motion.lid, goal_lid, k)
	motion.wide = lerpf(motion.wide, goal_wide, k)
	mouth_now = mouth_now.lerp(goal_mouth, 1.0 - exp(-10.0 * d))
	update_mouth()
