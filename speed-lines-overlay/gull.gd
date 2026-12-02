class_name Gull
extends Node3D
## A gull on a mooring post at the edge of the walkway. It sits still, turning its head now and then, until the skater has whizzed past it, then it hops aside, flaps and
## glides away on a curve out over the sea. Where it sits and when it goes are decided by the skater's distance, so a run repeats exactly. A few of them give one soft call.

## How far past the gull the skater is, in metres, when it takes off.
const HOP_AFTER := 3.5
## How high the mooring post is, in metres (the pier builds the post): the gull sits on top of it.
const POST_HEIGHT := 0.62
const HOP_SECONDS := 0.5
const FLIGHT_SECONDS := 3.0
const CALL_DB := -22.0

enum State { PERCHED, HOPPING, FLYING }

var state := State.PERCHED
var clock := 0.0
var side := 1.0
var seed_value := 0
var home := Vector3.ZERO
var sound_index := 0
var body := Node3D.new()
var wing_l := Node3D.new()
var wing_r := Node3D.new()
var head := Node3D.new()
var voice := AudioStreamPlayer.new()
var calls := false
## True once the skater has been seen on the far side of the gull, so a gull the skater has already passed (at the start of a run) never takes off.
var armed := false


func _ready() -> void:
	_build()
	add_child(voice)
	voice.stream = preload("res://sounds/gull.wav")
	voice.volume_db = CALL_DB


func _material(colour: Color, rough := 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	return m


func _part(parent: Node3D, mesh: Mesh, at: Vector3, material: Material, squash := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = at
	mi.scale = squash
	parent.add_child(mi)
	return mi


func _build() -> void:
	var white := _material(Color("#fbf8f1"), 0.55)
	var grey := _material(Color("#8a93a3"), 0.6)
	var orange := _material(Color("#ff9a3c"), 0.45)
	var dark := _material(Color("#14141c"), 0.2)
	add_child(body)
	body.position.y = POST_HEIGHT
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	_part(body, ball, Vector3(0.0, 0.17, 0.0), white, Vector3(0.2, 0.19, 0.34))
	_part(body, ball, Vector3(0.0, 0.2, -0.02), grey, Vector3(0.21, 0.07, 0.3)).position.y = 0.255
	var neck := Node3D.new()
	neck.position = Vector3(0.0, 0.26, 0.17)
	body.add_child(neck)
	neck.add_child(head)
	_part(head, ball, Vector3(0.0, 0.07, 0.02), white, Vector3(0.14, 0.14, 0.15))
	var beak := PrismMesh.new()
	beak.size = Vector3(0.05, 0.1, 0.045)
	var b := _part(head, beak, Vector3(0.0, 0.065, 0.11), orange)
	b.rotation.x = -PI / 2.0
	_part(head, ball, Vector3(0.05, 0.1, 0.07), dark, Vector3(0.025, 0.025, 0.025))
	_part(head, ball, Vector3(-0.05, 0.1, 0.07), dark, Vector3(0.025, 0.025, 0.025))
	var tail := PrismMesh.new()
	tail.size = Vector3(0.12, 0.2, 0.025)
	var t := _part(body, tail, Vector3(0.0, 0.2, -0.28), grey)
	t.rotation.x = -PI / 2.0 + 0.2
	var leg := CylinderMesh.new()
	leg.top_radius = 0.01
	leg.bottom_radius = 0.01
	leg.height = 0.12
	_part(body, leg, Vector3(0.05, 0.06, 0.0), orange)
	_part(body, leg, Vector3(-0.05, 0.06, 0.0), orange)
	var wing := BoxMesh.new()
	wing.size = Vector3(0.3, 0.015, 0.2)
	for w in [wing_l, wing_r]:
		var sign_x: float = 1.0 if w == wing_l else -1.0
		w.position = Vector3(0.18 * sign_x, 0.22, 0.0)
		body.add_child(w)
		var feather := _part(w, wing, Vector3(0.15 * sign_x, 0.0, -0.02), grey)
		_part(w, wing, Vector3(0.28 * sign_x, 0.0, -0.05), dark, Vector3(0.5, 1.0, 0.7))
		feather.scale = Vector3(1.0, 1.0, 1.0)


## Sit at `at` (in the section's space), facing out along the rail, with its own seed.
func perch(at: Vector3, rail_side: float, seed_number: int) -> void:
	side = rail_side
	seed_value = seed_number
	home = at
	position = at
	state = State.PERCHED
	clock = 0.0
	armed = false
	visible = true
	body.rotation = Vector3.ZERO
	body.position = Vector3(0.0, POST_HEIGHT, 0.0)
	# Facing along the rail toward the oncoming skater, a little turned in.
	rotation.y = PI - 0.3 * side
	calls = (seed_number % 12) == 0
	wing_l.rotation = Vector3(0.0, 0.0, -0.5)
	wing_r.rotation = Vector3(0.0, 0.0, 0.5)
	voice.pitch_scale = 0.9 + 0.2 * fposmod(sin(float(seed_number) * 12.9898) * 43758.5453, 1.0)


func update(skater_z: float, delta: float) -> void:
	if not visible:
		return
	clock += delta
	match state:
		State.PERCHED:
			# A little head turn now and then, and a breath.
			head.rotation.y = 0.5 * sin(clock * 0.9 + seed_value) * clampf(sin(clock * 0.37 + seed_value * 2.0) * 2.0, -1.0, 1.0)
			body.position.y = POST_HEIGHT + 0.004 * sin(clock * 2.6)
			var passed := skater_z < global_position.z - HOP_AFTER
			armed = armed or not passed
			if armed and passed:
				state = State.HOPPING
				clock = 0.0
				if calls:
					voice.play()
		State.HOPPING:
			var t := clock / HOP_SECONDS
			var lift := sin(minf(t, 1.0) * PI) * 0.35
			body.position = Vector3(0.0, POST_HEIGHT + lift, 0.0)
			position = home + Vector3(side * 0.3 * minf(t, 1.0), 0.0, 0.0)
			rotation.y = lerp_angle(PI - 0.3 * side, PI / 2.0 * side, minf(t, 1.0))
			var flap := sin(clock * 38.0) * 0.8
			wing_l.rotation.z = -0.5 + flap
			wing_r.rotation.z = 0.5 - flap
			if t >= 1.0:
				state = State.FLYING
				clock = 0.0
		State.FLYING:
			var t := clock / FLIGHT_SECONDS
			var flap := sin(clock * 20.0) * 0.7
			wing_l.rotation.z = flap * 0.6
			wing_r.rotation.z = -flap * 0.6
			# Out over the sea and up, curving back toward the shore (the way the skater came from).
			position = home + Vector3(side * (0.3 + 3.5 * t), 0.7 * t + 2.2 * t * t, 5.0 * t * t)
			body.rotation = Vector3(-0.35, 0.0, 0.0)
			rotation.y = PI / 2.0 * side + (-0.6 * side) * t
			if t >= 1.0:
				visible = false
