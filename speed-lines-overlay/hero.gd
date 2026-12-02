class_name Hero
extends Plush
## The skater plush: roller skates on its feet, a helmet, and a pose that goes with the speed. At speed it leans into the wind with its arms swinging and a wide
## grin, its feet stroking; braking it sits back, arms out, mouth open; stopped it stands and breathes. The Skater node moves it; this node only decides how the
## plush carries itself.

const SCALE := 0.86
## How far the skate wheels lift the plush off the boards, in metres.
const LIFT := 0.04
const WHEEL_RADIUS := 0.04
## The arms at speed: out and a little forward, swinging back and forth with the stride.
const ARM_L := Vector3(0.5, 0.5, 0.16)
const ARM_R := Vector3(-0.5, 0.5, 0.16)
const ARM_SWING := 0.2
const ARM_BRAKE_L := Vector3(0.62, 0.62, 0.02)
const ARM_BRAKE_R := Vector3(-0.62, 0.62, 0.02)
const ARM_REST_L := Vector3(0.52, 0.16, 0.04)
const ARM_REST_R := Vector3(-0.52, 0.16, 0.04)
## How far the body leans forward at full speed, in degrees, and how far the head turns toward the camera.
const LEAN_DEGREES := 15.0
const HEAD_TURN := 10.0
## How far the plush slews round while braking, in degrees, and how far it leans back.
const SKID_DEGREES := 26.0
const BRAKE_LEAN := -12.0

var clock := 0.0
var current_clip := &""
var wheels: Array[Node3D] = []
var spin := 0.0
## How far the plush is slewed sideways while it skids to a stop, in degrees. The face stays turned toward the camera.
var skid := 0.0



func _dress() -> void:
	scale = Vector3.ONE * SCALE
	position.y = LIFT
	tint.set_shader_parameter(&"outfit", 1)
	tint.set_shader_parameter(&"rim_colour", Vector3(1.0, 0.72, 0.5))
	tint.set_shader_parameter(&"glow_scale", 0.6)
	tint.set_shader_parameter(&"rim_strength", 0.4)
	motion.arm_stretch = 1.6
	for clip: StringName in [&"walk", &"run"]:
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_skates(&"L", 1.0)
	_skates(&"R", -1.0)
	_helmet()
	reset_pose()


func _material(colour: Color, rough := 0.5, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.metallic = metal
	return m


## A roller skate on one foot: a coral boot with a cream cuff and a toe cap, a dark frame and four wheels with yellow hubs. It rides on the foot bone.
func _skates(side: StringName, sign_x: float) -> void:
	var skate := Node3D.new()
	add_child(skate)
	skate.position = Vector3(0.148 * sign_x, 0.0, 0.0)
	var boot := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.085
	capsule.height = 0.4
	capsule.radial_segments = 24
	capsule.rings = 8
	boot.mesh = capsule
	boot.material_override = _material(Color("#f4f1e6"), 0.35)
	boot.rotation.x = PI / 2.0
	boot.position = Vector3(0.0, 0.085, 0.045)
	boot.scale = Vector3(1.0, 1.0, 1.15)
	skate.add_child(boot)
	var cuff := MeshInstance3D.new()
	var cuff_mesh := CylinderMesh.new()
	cuff_mesh.top_radius = 0.09
	cuff_mesh.bottom_radius = 0.1
	cuff_mesh.height = 0.07
	cuff.mesh = cuff_mesh
	cuff.material_override = _material(Color("#2ec4b6"), 0.6)
	cuff.position = Vector3(0.0, 0.17, -0.03)
	skate.add_child(cuff)
	var cap := MeshInstance3D.new()
	var cap_mesh := SphereMesh.new()
	cap_mesh.radius = 0.075
	cap_mesh.height = 0.15
	cap.mesh = cap_mesh
	cap.material_override = _material(Color("#2ec4b6"), 0.4)
	cap.position = Vector3(0.0, 0.07, 0.19)
	cap.scale = Vector3(1.0, 0.8, 1.1)
	skate.add_child(cap)
	var frame := MeshInstance3D.new()
	var frame_mesh := BoxMesh.new()
	frame_mesh.size = Vector3(0.06, 0.03, 0.36)
	frame.mesh = frame_mesh
	frame.material_override = _material(Color("#2b2a3a"), 0.4, 0.6)
	frame.position = Vector3(0.0, -0.002, 0.07)
	skate.add_child(frame)
	for k in 4:
		var wheel := Node3D.new()
		wheel.position = Vector3(0.0, -0.002, -0.06 + 0.12 * k)
		skate.add_child(wheel)
		var tyre := MeshInstance3D.new()
		var tyre_mesh := CylinderMesh.new()
		tyre_mesh.top_radius = WHEEL_RADIUS
		tyre_mesh.bottom_radius = WHEEL_RADIUS
		tyre_mesh.height = 0.07
		tyre_mesh.radial_segments = 20
		tyre.mesh = tyre_mesh
		tyre.material_override = _material(Color("#f4f1e6"), 0.45)
		tyre.rotation.z = PI / 2.0
		wheel.add_child(tyre)
		var hub := MeshInstance3D.new()
		var hub_mesh := CylinderMesh.new()
		hub_mesh.top_radius = 0.02
		hub_mesh.bottom_radius = 0.02
		hub_mesh.height = 0.08
		hub.mesh = hub_mesh
		hub.material_override = _material(Color("#ffb703"), 0.3, 0.4)
		hub.rotation.z = PI / 2.0
		wheel.add_child(hub)
		var spoke := MeshInstance3D.new()
		var spoke_mesh := BoxMesh.new()
		spoke_mesh.size = Vector3(0.082, 0.012, 0.06)
		spoke.mesh = spoke_mesh
		spoke.material_override = _material(Color("#c47a00"), 0.4)
		wheel.add_child(spoke)
		wheels.append(wheel)
	motion.follow(&"DEF-foot." + side, skate)


## A snug skate helmet: a low shell that sits on the crown with a coral rim, small enough to leave the cog bumps at the sides of the head showing. It rides on the head bone.
func _helmet() -> void:
	var helmet := Node3D.new()
	add_child(helmet)
	helmet.position = Vector3(0.0, 1.0, 0.0)
	helmet.rotation.x = deg_to_rad(4.0)
	var shell := MeshInstance3D.new()
	var dome := SphereMesh.new()
	dome.radius = 0.4
	dome.height = 0.3
	dome.is_hemisphere = true
	dome.radial_segments = 40
	dome.rings = 14
	shell.mesh = dome
	shell.scale = Vector3(0.74, 1.0, 1.0)
	shell.material_override = _material(Color("#ffd23f"), 0.3)
	helmet.add_child(shell)
	var stripe := MeshInstance3D.new()
	var band := TorusMesh.new()
	band.inner_radius = 0.385
	band.outer_radius = 0.415
	band.rings = 40
	band.ring_segments = 8
	stripe.mesh = band
	stripe.scale = Vector3(0.74, 1.0, 1.0)
	stripe.material_override = _material(Color("#ff6f61"), 0.35)
	stripe.position = Vector3(0.0, 0.01, 0.0)
	helmet.add_child(stripe)
	motion.follow(&"DEF-head", helmet)


func reset_pose() -> void:
	clock = 0.0
	current_clip = &""
	spin = 0.0
	skid = 0.0
	rotation.y = PI
	motion.reset()
	motion.arm_stretch = 1.6
	motion.hand_l = ARM_L
	motion.hand_r = ARM_R
	motion.elbow_l = Vector3(0.9, -0.5, -0.2)
	motion.elbow_r = Vector3(-0.9, -0.5, -0.2)
	_play(&"run")


func _play(clip: StringName, blend := 0.15) -> void:
	if current_clip != clip:
		current_clip = clip
		player.play(clip, blend)


## One step: the Skater says how fast it is going and whether it is braking.
func step(delta: float, speed: float, braking: bool) -> void:
	clock += delta
	var share := clampf(speed / Skater.TOP_SPEED, 0.0, 1.0)
	var k := 1.0 - exp(-10.0 * delta)
	var rolling := share > 0.06
	_play(&"run" if rolling and not braking else &"idle", 0.2)
	player.speed_scale = lerpf(0.5, 0.75, share)
	var phase := 0.0
	if current_clip == &"run" and player.current_animation_length > 0.0:
		phase = player.current_animation_position / player.current_animation_length * TAU
	var swing := sin(phase) * ARM_SWING
	var want_l := ARM_REST_L
	var want_r := ARM_REST_R
	if rolling:
		want_l = ARM_L + Vector3(0.0, 0.0, swing)
		want_r = ARM_R + Vector3(0.0, 0.0, -swing)
	if braking and rolling:
		want_l = ARM_BRAKE_L
		want_r = ARM_BRAKE_R
	motion.hand_l = motion.hand_l.lerp(want_l, k)
	motion.hand_r = motion.hand_r.lerp(want_r, k)
	motion.elbow_l = Vector3(0.9, -0.5, -0.2)
	motion.elbow_r = Vector3(-0.9, -0.5, -0.2)
	var lean := LEAN_DEGREES * share
	if braking and rolling:
		lean = BRAKE_LEAN
	motion.lean = lerpf(motion.lean, lean, k)
	motion.pitch = lerpf(motion.pitch, -4.0 * share, k)
	motion.look_yaw = lerpf(motion.look_yaw, HEAD_TURN, k)
	motion.tilt = lerpf(motion.tilt, 3.0 * sin(clock * 3.1) * share, k)
	motion.wide = lerpf(motion.wide, 0.35 * share, k)
	motion.lid = 0.0
	# Braking: the plush slews sideways on its skates, and keeps its eyes open so the face reads the whole way down.
	skid = lerpf(skid, SKID_DEGREES if braking and rolling else 0.0, k)
	rotation.y = PI + deg_to_rad(skid)
	if braking and rolling:
		motion.next_blink = maxf(motion.next_blink, 0.5)
	motion.shift = Vector3(0.0, -0.02 * share, 0.0)
	# The mouth: a wide open grin at speed, a round "o" while braking, a soft smile when it has stopped.
	var grin := Vector3(0.19, 0.06, 0.0)
	var surprise := Vector3(0.09, 0.075, 0.4)
	var soft := Vector3(0.14, 0.018, 0.0)
	var goal := soft.lerp(grin, share)
	if braking and rolling:
		goal = surprise
	mouth_now = mouth_now.lerp(goal, 1.0 - exp(-14.0 * delta))
	update_mouth()
	# The wheels turn with the ground: the distance travelled over the wheel's radius.
	spin += speed * delta / WHEEL_RADIUS
	for wheel in wheels:
		wheel.rotation.x = -spin
