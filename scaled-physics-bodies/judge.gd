class_name Judge
extends Plush
## The judge: a plush in a navy blazer, a red bow tie and a bowler hat, holding a clipboard and a pencil. It stands on the weighing deck making notes,
## goes wide-eyed when a pumpkin comes down the ramp, hops out of the way to the far side of the scale, and watches the pumpkin from there with a relieved
## smile. It never dances. Its face stays toward the camera through every move.
##
## Poses are written in the plush's own space: +Y up, +Z in front of it, +X to its left, in metres.

const SCALE := 0.92
## How far it is turned from facing the camera, toward the ramp, in degrees.
const TURN := -24.0
## It hops when a pumpkin comes closer than this along the lane, and lands this far to the side.
const DODGE_DISTANCE := 2.6
const HOP_SECONDS := 0.62
const HOP_HEIGHT := 0.55
const HOP_TO := Vector3(0.0, 0.0, -1.55)
const HOLD_L := Vector3(0.36, 0.56, 0.27)
const HOLD_R := Vector3(-0.16, 0.6, 0.34)
const POSE_RATE := 11.0

var clock := 0.0
var home := Vector3.ZERO
var hopping := false
var hopped := false
var hop_clock := 0.0
var start_position := Vector3.ZERO
var scare := 0.0
var relief := 0.0
var clipboard := Node3D.new()
var tween: Tween


func _dress() -> void:
	scale = Vector3.ONE * SCALE
	tint.set_shader_parameter(&"outfit", 2)
	tint.set_shader_parameter(&"rim_colour", Vector3(1.0, 0.9, 0.7))
	tint.set_shader_parameter(&"rim_strength", 0.35)
	motion.arm_stretch = 1.5
	_make_hat()
	_make_clipboard()
	reset_pose()


func reset_pose() -> void:
	hopping = false
	hopped = false
	hop_clock = 0.0
	clock = 0.0
	scare = 0.0
	relief = 0.0
	motion.reset()
	motion.arm_stretch = 1.5
	mouth_now = Vector3(0.1, 0.012, 1.0)
	update_mouth()
	if start_position != Vector3.ZERO:
		position = start_position
	stand()


func remember_place() -> void:
	start_position = position


## Called every physics tick with how far the nearest pumpkin is from the judge along the lane (positive when it is on its way here).
func step(delta: float, nearest_pumpkin_gap: float) -> void:
	clock += delta
	if not hopped and not hopping and nearest_pumpkin_gap < DODGE_DISTANCE and nearest_pumpkin_gap > -1.0:
		hop()
	if hopping:
		hop_clock += delta
		var t := clampf(hop_clock / HOP_SECONDS, 0.0, 1.0)
		var along := start_position.lerp(start_position + HOP_TO, smoothstep(0.0, 1.0, t))
		position = along + Vector3(0.0, 4.0 * HOP_HEIGHT * t * (1.0 - t), 0.0)
		if t >= 1.0:
			hopping = false
			hopped = true
			stand()
	var k := 1.0 - exp(-POSE_RATE * delta)
	var alarm := 1.0 if (hopping or (not hopped and nearest_pumpkin_gap < DODGE_DISTANCE * 1.5)) else 0.0
	scare = lerpf(scare, alarm, 1.0 - exp(-12.0 * delta))
	relief = lerpf(relief, 1.0 if hopped else 0.0, 1.0 - exp(-4.0 * delta))
	var writing := sin(clock * 9.0) * 0.012 * (1.0 - scare)
	motion.hand_l = HOLD_L + Vector3(0.0, 0.1 * scare, 0.0)
	motion.hand_r = HOLD_R + Vector3(0.0, writing + 0.18 * scare, writing * 0.5) * 1.0
	motion.elbow_l = Vector3(0.8, -0.8, -0.3)
	motion.elbow_r = Vector3(-0.8, -0.8, -0.3)
	motion.thumb_l = Vector3(0.0, 1.0, 0.0)
	motion.thumb_r = Vector3(0.0, 1.0, 0.0)
	motion.across_l = Vector3(0.0, 0.0, 1.0)
	motion.across_r = Vector3(0.3, 0.3, 1.0).normalized()
	motion.lean = lerpf(motion.lean, -6.0 * scare + 2.0 * relief, k)
	motion.pitch = lerpf(motion.pitch, -4.0 * scare, k)
	motion.wide = lerpf(motion.wide, 0.15 + 0.7 * scare, k)
	motion.gaze = lerpf(motion.gaze, -0.7, k)
	var calm := Vector3(0.1, 0.012, 1.0)
	var gasp := Vector3(0.1, 0.08, 0.0)
	var smile := Vector3(0.3, 0.1, 1.0)
	mouth_now = mouth_now.lerp(calm.lerp(gasp, scare).lerp(smile, relief * (1.0 - scare)), 1.0 - exp(-14.0 * delta))
	update_mouth()


func hop() -> void:
	hopping = true
	hop_clock = 0.0
	player.play(&"up")


func _make_hat() -> void:
	var hat := Node3D.new()
	var felt := StandardMaterial3D.new()
	felt.albedo_color = Color("#262a3a")
	felt.roughness = 0.75
	var band := StandardMaterial3D.new()
	band.albedo_color = Color("#d9a63b")
	band.roughness = 0.4
	band.metallic = 0.4
	var brim := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.42, 0.0), Vector2(0.46, 0.025), Vector2(0.42, 0.04), Vector2(0.0, 0.04)])
	var brim_node := MeshInstance3D.new()
	brim_node.mesh = Lathe.mesh(brim, 36, true)
	brim_node.material_override = felt
	hat.add_child(brim_node)
	var dome := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.28, 0.0), Vector2(0.3, 0.06), Vector2(0.29, 0.14), Vector2(0.24, 0.22), Vector2(0.14, 0.27), Vector2(0.0, 0.285),
	])
	var dome_node := MeshInstance3D.new()
	dome_node.mesh = Lathe.mesh(dome, 32, true)
	dome_node.material_override = felt
	dome_node.position = Vector3(0.0, 0.03, 0.0)
	hat.add_child(dome_node)
	var ring := CylinderMesh.new()
	ring.top_radius = 0.298
	ring.bottom_radius = 0.298
	ring.height = 0.04
	ring.radial_segments = 32
	ring.rings = 1
	var ring_node := MeshInstance3D.new()
	ring_node.mesh = ring
	ring_node.material_override = band
	ring_node.position = Vector3(0.0, 0.07, 0.0)
	hat.add_child(ring_node)
	add_child(hat)
	hat.position = Vector3(0.0, 1.1, -0.03)
	hat.rotation_degrees = Vector3(-6.0, 0.0, -4.0)
	motion.follow(&"DEF-head", hat)


## A clipboard in the left paw, held up against the chest with the paper toward the camera, and a pencil in the right.
func _make_clipboard() -> void:
	paw_l.add_child(clipboard)
	clipboard.transform = Transform3D(Basis(Vector3(0.0, 0.0, 1.0), Vector3(0.0, 1.0, 0.0), Vector3(-1.0, 0.0, 0.0)), Vector3(0.0, 0.1, 0.0))
	var board := MeshInstance3D.new()
	var board_mesh := BoxMesh.new()
	board_mesh.size = Vector3(0.03, 0.4, 0.3)
	board.mesh = board_mesh
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("#a56f3a")
	wood.roughness = 0.7
	board.material_override = wood
	board.position = Vector3(0.0, 0.08, 0.0)
	clipboard.add_child(board)
	var paper := MeshInstance3D.new()
	var paper_mesh := BoxMesh.new()
	paper_mesh.size = Vector3(0.012, 0.33, 0.25)
	paper.mesh = paper_mesh
	var white := StandardMaterial3D.new()
	white.albedo_color = Color("#fffaf0")
	white.roughness = 0.9
	paper.material_override = white
	paper.position = Vector3(0.02, 0.06, 0.0)
	clipboard.add_child(paper)
	var clip := MeshInstance3D.new()
	var clip_mesh := BoxMesh.new()
	clip_mesh.size = Vector3(0.025, 0.05, 0.12)
	clip.mesh = clip_mesh
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("#c3c8d2")
	steel.metallic = 0.9
	steel.roughness = 0.3
	clip.material_override = steel
	clip.position = Vector3(0.03, 0.26, 0.0)
	clipboard.add_child(clip)
	for i in 4:
		var line := MeshInstance3D.new()
		var line_mesh := BoxMesh.new()
		line_mesh.size = Vector3(0.004, 0.012, 0.19 - 0.025 * float(i))
		line.mesh = line_mesh
		var ink := StandardMaterial3D.new()
		ink.albedo_color = Color("#46506a")
		ink.roughness = 0.9
		line.material_override = ink
		line.position = Vector3(0.027, 0.15 - 0.045 * float(i), -0.02 * float(i % 2))
		clipboard.add_child(line)
	var pencil := MeshInstance3D.new()
	var pencil_mesh := CylinderMesh.new()
	pencil_mesh.top_radius = 0.01
	pencil_mesh.bottom_radius = 0.01
	pencil_mesh.height = 0.2
	pencil_mesh.radial_segments = 6
	pencil.mesh = pencil_mesh
	var yellow := StandardMaterial3D.new()
	yellow.albedo_color = Color("#f2c21b")
	pencil.material_override = yellow
	paw_r.add_child(pencil)
	pencil.transform = Transform3D(Basis(Vector3(0.0, 1.0, 0.0), Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0)), Vector3(0.0, 0.08, 0.0))
