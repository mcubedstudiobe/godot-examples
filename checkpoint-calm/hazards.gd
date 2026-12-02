class_name Hazards
extends Node3D
## The three toy hazards on the path. They run on one deterministic clock (`clock`, in seconds since the course was reset), so every take plays the
## same course: a painted ball rolls across the path, a padded hammer sweeps over it at head height, and a spring piston stomps a slab in it.
## Nothing here knows about the checkpoint: the hazards go on exactly as before once the game has saved.

signal stomped

## The rolling ball: where it crosses the path, how big it is, how far it rolls either side of the middle, and how long a round trip takes.
const BALL_Z := -6.5
const BALL_RADIUS := 0.42
const BALL_SPAN := 1.2
const BALL_PERIOD := 2.4
## The padded hammer: a post at the edge of the path, an arm that sweeps across it, and how high the arm runs above the ground.
const HAMMER_POST := Vector3(-1.2, 0.0, -4.7)
const HAMMER_ARM := 2.4
const HAMMER_SWING_DEGREES := 25.0
const HAMMER_PERIOD := 2.6
const HAMMER_HEIGHT := 0.72
const HAMMER_THICKNESS := 0.34
## The spring piston: where its stomp lands, how long a cycle is, how high its head rests and how low it stomps.
const PISTON_AT := Vector3(0.0, 0.0, -2.9)
const PISTON_PERIOD := 2.0
const PISTON_REST := 1.55
const PISTON_LOW := 0.3
const PISTON_RADIUS := 0.55
## How long the head takes to come down, to stay down, and to go back up, as shares of a cycle.
const PISTON_DROP := 0.1
const PISTON_STAY := 0.12
const PISTON_LIFT := 0.3
## When in the cycle the stomp starts.
const PISTON_PHASE := 0.25
## The underside of the gantry beam, where the spring is fixed.
const SPRING_TOP := 2.3

var clock := 0.0
var ball: MeshInstance3D
var hammer_arm: Node3D
var piston_head: Node3D
var spring: MeshInstance3D
var was_down := false
var thunk := AudioStreamPlayer.new()


func _ready() -> void:
	_make_ball()
	_make_hammer()
	_make_piston()
	thunk.stream = load("res://sounds/thunk.wav")
	thunk.bus = &"Effects"
	thunk.volume_db = -14.0
	add_child(thunk)
	reset()


func reset() -> void:
	clock = 0.0
	was_down = false
	_pose()


func _physics_process(delta: float) -> void:
	clock += delta
	_pose()
	var down := piston_head.position.y < PISTON_LOW + 0.05
	if down and not was_down:
		thunk.play()
		stomped.emit()
	was_down = down


## The ball's x, the hammer's angle (degrees from straight across the path) and the piston head's height, each a plain function of the clock.
func ball_x(t: float) -> float:
	return BALL_SPAN * sin(TAU * t / BALL_PERIOD)


func hammer_angle(t: float) -> float:
	return HAMMER_SWING_DEGREES * sin(TAU * t / HAMMER_PERIOD + 1.0)


func piston_y(t: float) -> float:
	var cycle := fposmod(t / PISTON_PERIOD - PISTON_PHASE, 1.0)
	if cycle < PISTON_DROP:
		return lerpf(PISTON_REST, PISTON_LOW, pow(cycle / PISTON_DROP, 2.0))
	if cycle < PISTON_DROP + PISTON_STAY:
		return PISTON_LOW
	if cycle < PISTON_DROP + PISTON_STAY + PISTON_LIFT:
		var k := (cycle - PISTON_DROP - PISTON_STAY) / PISTON_LIFT
		return lerpf(PISTON_LOW, PISTON_REST, k * k * (3.0 - 2.0 * k))
	return PISTON_REST


func _pose() -> void:
	ball.position = Vector3(ball_x(clock), BALL_RADIUS, BALL_Z)
	# It rolls: the turn follows the distance it has gone.
	ball.rotation.z = -ball.position.x / BALL_RADIUS
	hammer_arm.rotation_degrees.y = hammer_angle(clock)
	piston_head.position.y = piston_y(clock)
	# The spring runs from the top of the head to the underside of the beam, so it squashes as the head comes down.
	var from := piston_head.position.y + 0.15
	spring.position.y = from
	spring.scale.y = maxf(SPRING_TOP - from, 0.05)


## What a body standing at `at` (feet), `height` tall, is touching: &"ball", &"hammer", &"piston" or &"" for nothing.
func touching(at: Vector3, height: float) -> StringName:
	var flat := Vector2(at.x, at.z)
	var top := at.y + height
	var ball_flat := Vector2(ball.position.x, ball.position.z)
	if flat.distance_to(ball_flat) < BALL_RADIUS + 0.22 and at.y < BALL_RADIUS * 1.6:
		return &"ball"
	var post := Vector2(HAMMER_POST.x, HAMMER_POST.z)
	var angle := deg_to_rad(hammer_angle(clock))
	var tip := post + Vector2(cos(angle), sin(angle)) * HAMMER_ARM
	if _segment_distance(flat, post + (tip - post).normalized() * 0.5, tip) < HAMMER_THICKNESS * 0.5 + 0.22:
		if top > HAMMER_HEIGHT - HAMMER_THICKNESS * 0.5 and at.y < HAMMER_HEIGHT + HAMMER_THICKNESS * 0.5:
			return &"hammer"
	if flat.distance_to(Vector2(PISTON_AT.x, PISTON_AT.z)) < PISTON_RADIUS + 0.15:
		if piston_head.position.y - 0.3 < top and piston_head.position.y < PISTON_LOW + 0.5 and at.y < piston_head.position.y + 0.1:
			return &"piston"
	return &""


func _segment_distance(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.dot(ab), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func paint(colour: Color, rough := 0.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.rim_enabled = true
	m.rim = 0.25
	m.rim_tint = 0.6
	return m


func _make_ball() -> void:
	ball = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = BALL_RADIUS
	sphere.height = BALL_RADIUS * 2.0
	sphere.radial_segments = 48
	sphere.rings = 24
	ball.mesh = sphere
	var m := ShaderMaterial.new()
	m.shader = load("res://toy_ball.gdshader")
	ball.material_override = m
	add_child(ball)


func _make_hammer() -> void:
	var post := Node3D.new()
	post.position = HAMMER_POST
	add_child(post)
	var pole := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.1
	cylinder.bottom_radius = 0.13
	cylinder.height = HAMMER_HEIGHT + 0.5
	cylinder.radial_segments = 24
	pole.mesh = cylinder
	pole.material_override = paint(Color("#2f7fd6"))
	pole.position.y = (HAMMER_HEIGHT + 0.5) * 0.5
	post.add_child(pole)
	var cap := MeshInstance3D.new()
	var dome := SphereMesh.new()
	dome.radius = 0.15
	dome.height = 0.22
	cap.mesh = dome
	cap.material_override = paint(Color("#ffc233"))
	cap.position.y = HAMMER_HEIGHT + 0.5
	post.add_child(cap)
	hammer_arm = Node3D.new()
	hammer_arm.position.y = HAMMER_HEIGHT
	post.add_child(hammer_arm)
	# The arm runs along local +X; the sweep turns it about the post.
	var bar := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.075
	capsule.height = HAMMER_ARM
	capsule.radial_segments = 24
	bar.mesh = capsule
	bar.rotation_degrees.z = 90.0
	bar.position.x = HAMMER_ARM * 0.5
	bar.material_override = paint(Color("#2f7fd6"))
	hammer_arm.add_child(bar)
	var head := MeshInstance3D.new()
	var pad := CapsuleMesh.new()
	pad.radius = HAMMER_THICKNESS * 0.5
	pad.height = 0.8
	pad.radial_segments = 32
	pad.rings = 12
	head.mesh = pad
	head.rotation_degrees.x = 90.0
	head.position.x = HAMMER_ARM
	var cushion := ShaderMaterial.new()
	cushion.shader = load("res://cushion.gdshader")
	cushion.set_shader_parameter(&"cloth", Color("#ff5a5f"))
	head.material_override = cushion
	hammer_arm.add_child(head)
	for end in [-0.3, 0.3]:
		var band := MeshInstance3D.new()
		var ring := CylinderMesh.new()
		ring.top_radius = HAMMER_THICKNESS * 0.5 + 0.008
		ring.bottom_radius = HAMMER_THICKNESS * 0.5 + 0.008
		ring.height = 0.05
		ring.radial_segments = 32
		band.mesh = ring
		band.rotation_degrees.x = 90.0
		band.position = Vector3(HAMMER_ARM, 0.0, end)
		band.material_override = paint(Color("#ffc233"))
		hammer_arm.add_child(band)


func _make_piston() -> void:
	var root := Node3D.new()
	root.position = PISTON_AT
	add_child(root)
	var blue := paint(Color("#2f7fd6"))
	var yellow := paint(Color("#ffc233"))
	# A gantry over the path: two posts and a beam.
	for side in [-1.35, 1.35]:
		var leg := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.22, 2.45, 0.22)
		leg.mesh = box
		leg.position = Vector3(side, 1.225, 0.0)
		leg.material_override = blue
		root.add_child(leg)
	var beam := MeshInstance3D.new()
	var beam_box := BoxMesh.new()
	beam_box.size = Vector3(2.9, 0.28, 0.32)
	beam.mesh = beam_box
	beam.position = Vector3(0.0, 2.45, 0.0)
	beam.material_override = blue
	root.add_child(beam)
	var plate := MeshInstance3D.new()
	var slab := CylinderMesh.new()
	slab.top_radius = PISTON_RADIUS + 0.12
	slab.bottom_radius = PISTON_RADIUS + 0.16
	slab.height = 0.07
	slab.radial_segments = 40
	plate.mesh = slab
	plate.position.y = 0.035
	plate.material_override = paint(Color("#ffc233"), 0.4)
	root.add_child(plate)
	piston_head = Node3D.new()
	root.add_child(piston_head)
	var head := MeshInstance3D.new()
	var pad := CylinderMesh.new()
	pad.top_radius = PISTON_RADIUS
	pad.bottom_radius = PISTON_RADIUS * 0.96
	pad.height = 0.3
	pad.radial_segments = 40
	head.mesh = pad
	var cushion := ShaderMaterial.new()
	cushion.shader = load("res://cushion.gdshader")
	cushion.set_shader_parameter(&"cloth", Color("#ff5a5f"))
	head.material_override = cushion
	piston_head.add_child(head)
	var rod := MeshInstance3D.new()
	var rod_mesh := CylinderMesh.new()
	rod_mesh.top_radius = 0.07
	rod_mesh.bottom_radius = 0.07
	rod_mesh.height = 2.3
	rod.mesh = rod_mesh
	rod.position.y = 0.15 + 1.15
	rod.material_override = paint(Color("#d8dde6"), 0.25)
	piston_head.add_child(rod)
	# The spring: a coil between the head and the beam. Its height follows the head, so it squashes as the head comes down.
	spring = MeshInstance3D.new()
	spring.mesh = _coil(0.2, 0.034, 8.0, 1.0)
	spring.material_override = paint(Color("#e8edf5"), 0.3)
	root.add_child(spring)
	piston_head.position.y = PISTON_REST


## A coil of wire: a helix of `turns` turns, `radius` wide, one unit tall (scale it to the height it needs).
func _coil(radius: float, wire: float, turns: float, height: float) -> ArrayMesh:
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	var steps := int(turns * 20.0)
	for i in steps + 1:
		var f := float(i) / float(steps)
		var a := f * turns * TAU
		points.append(Vector3(cos(a) * radius, f * height, sin(a) * radius))
		radii.append(wire)
	return Lathe.tube(points, radii, 8)
