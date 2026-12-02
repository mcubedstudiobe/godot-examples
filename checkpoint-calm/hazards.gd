class_name Hazards
extends Node3D
## The three hazards on the cliff path. They run on one deterministic clock (`clock`, in seconds since the course was reset), so every take plays the
## same course: a round pebble rolls across the path, a swinging log sweeps over it at head height, and a dropping log, hung from a wooden frame by
## ropes, slams down on a stone slab in it. Nothing here knows about the checkpoint: the hazards go on exactly as before once the game has saved.

signal slammed

## The rolling pebble: where it crosses the path, how big it is, how far it rolls either side of the middle, and how long a round trip takes.
const PEBBLE_Z := -6.5
const PEBBLE_RADIUS := 0.42
const PEBBLE_SPAN := 1.2
const PEBBLE_PERIOD := 2.4
## The swinging log: a post at the edge of the path, a log that sweeps across it, and how high the log runs above the ground.
const SWING_POST := Vector3(-1.2, 0.0, -4.7)
const SWING_ARM := 2.4
const SWING_SWING_DEGREES := 25.0
const SWING_PERIOD := 2.6
const SWING_HEIGHT := 0.72
const SWING_THICKNESS := 0.34
## The dropping log: where its slam lands, how long a cycle is, how high the log rests and how low it slams.
const DROP_AT := Vector3(0.0, 0.0, -2.9)
const DROP_PERIOD := 2.0
const DROP_REST := 1.55
const DROP_LOW := 0.3
const DROP_RADIUS := 0.55
## How long the head takes to come down, to stay down, and to go back up, as shares of a cycle.
const DROP_DROP := 0.1
const DROP_STAY := 0.12
const DROP_LIFT := 0.3
## When in the cycle the slam starts.
const DROP_PHASE := 0.25
## The underside of the frame's beam, where the ropes are tied.
const ROPE_TOP := 5.0
## Half the width of the dropping log's frame: wide enough that a camera in front of the log never has a post across its view of the path.
const FRAME_HALF := 2.4

var clock := 0.0
var pebble: MeshInstance3D
var swing_log: Node3D
var drop_log: Node3D
var ropes: Node3D
var was_down := false
var thunk := AudioStreamPlayer.new()


func _ready() -> void:
	_make_pebble()
	_make_swing_log()
	_make_drop_log()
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
	var down := drop_log.position.y < DROP_LOW + 0.05
	if down and not was_down:
		thunk.play()
		slammed.emit()
	was_down = down


## The pebble's x, the swinging log's angle (degrees from straight across the path) and the dropping log's height, each a plain function of the clock.
func pebble_x(t: float) -> float:
	return PEBBLE_SPAN * sin(TAU * t / PEBBLE_PERIOD)


func swing_angle(t: float) -> float:
	return SWING_SWING_DEGREES * sin(TAU * t / SWING_PERIOD + 1.0)


func drop_y(t: float) -> float:
	var cycle := fposmod(t / DROP_PERIOD - DROP_PHASE, 1.0)
	if cycle < DROP_DROP:
		return lerpf(DROP_REST, DROP_LOW, pow(cycle / DROP_DROP, 2.0))
	if cycle < DROP_DROP + DROP_STAY:
		return DROP_LOW
	if cycle < DROP_DROP + DROP_STAY + DROP_LIFT:
		var k := (cycle - DROP_DROP - DROP_STAY) / DROP_LIFT
		return lerpf(DROP_LOW, DROP_REST, k * k * (3.0 - 2.0 * k))
	return DROP_REST


func _pose() -> void:
	pebble.position = Vector3(pebble_x(clock), PEBBLE_RADIUS, PEBBLE_Z)
	# It rolls: the turn follows the distance it has gone.
	pebble.rotation.z = -pebble.position.x / PEBBLE_RADIUS
	# The hit test treats the angle as a turn from +X toward +Z; a positive turn about Y carries +X toward -Z, so the drawn log takes the negative.
	swing_log.rotation_degrees.y = -swing_angle(clock)
	drop_log.position.y = drop_y(clock)
	# The ropes run from the top of the log to the underside of the beam, so they lengthen as the log comes down.
	var from := drop_log.position.y + 0.2
	ropes.position.y = from
	ropes.scale.y = maxf(ROPE_TOP - from, 0.05)


## What a body standing at `at` (feet), `height` tall, is touching: &"pebble", &"swing", &"drop" or &"" for nothing.
func touching(at: Vector3, height: float) -> StringName:
	var flat := Vector2(at.x, at.z)
	var top := at.y + height
	var pebble_flat := Vector2(pebble.position.x, pebble.position.z)
	if flat.distance_to(pebble_flat) < PEBBLE_RADIUS + 0.22 and at.y < PEBBLE_RADIUS * 1.6:
		return &"pebble"
	var post := Vector2(SWING_POST.x, SWING_POST.z)
	var angle := deg_to_rad(swing_angle(clock))
	var tip := post + Vector2(cos(angle), sin(angle)) * SWING_ARM
	if _segment_distance(flat, post + (tip - post).normalized() * 0.5, tip) < SWING_THICKNESS * 0.5 + 0.22:
		if top > SWING_HEIGHT - SWING_THICKNESS * 0.5 and at.y < SWING_HEIGHT + SWING_THICKNESS * 0.5:
			return &"swing"
	if flat.distance_to(Vector2(DROP_AT.x, DROP_AT.z)) < DROP_RADIUS + 0.15:
		if drop_log.position.y - 0.3 < top and drop_log.position.y < DROP_LOW + 0.5 and at.y < drop_log.position.y + 0.1:
			return &"drop"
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


func bark() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://bark.gdshader")
	return m


func _make_pebble() -> void:
	pebble = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = PEBBLE_RADIUS
	sphere.height = PEBBLE_RADIUS * 2.0
	sphere.radial_segments = 48
	sphere.rings = 24
	pebble.mesh = sphere
	var m := ShaderMaterial.new()
	m.shader = load("res://rock.gdshader")
	m.set_shader_parameter(&"in_mesh_space", true)
	m.set_shader_parameter(&"base", Color(0.74, 0.6, 0.5))
	m.set_shader_parameter(&"moss_amount", 0.0)
	pebble.material_override = m
	add_child(pebble)


func _make_swing_log() -> void:
	var post := Node3D.new()
	post.position = SWING_POST
	add_child(post)
	# The post: a standing log, lashed round with rope and capped with a flat stone.
	var pole := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.12
	cylinder.bottom_radius = 0.15
	cylinder.height = SWING_HEIGHT + 0.5
	cylinder.radial_segments = 24
	pole.mesh = cylinder
	pole.material_override = bark()
	pole.position.y = (SWING_HEIGHT + 0.5) * 0.5
	post.add_child(pole)
	var cap := MeshInstance3D.new()
	var stone := CylinderMesh.new()
	stone.top_radius = 0.17
	stone.bottom_radius = 0.19
	stone.height = 0.09
	cap.mesh = stone
	cap.material_override = paint(Color("#b9a58f"), 0.85)
	cap.position.y = SWING_HEIGHT + 0.5
	post.add_child(cap)
	swing_log = Node3D.new()
	swing_log.position.y = SWING_HEIGHT
	post.add_child(swing_log)
	# The log runs along local +X from the post to past the sweep's reach; the sweep turns it about the post.
	var log := MeshInstance3D.new()
	var trunk := CylinderMesh.new()
	trunk.top_radius = SWING_THICKNESS * 0.5
	trunk.bottom_radius = SWING_THICKNESS * 0.5
	trunk.height = SWING_ARM + 0.3
	trunk.radial_segments = 32
	log.mesh = trunk
	log.rotation_degrees.z = 90.0
	log.position.x = (SWING_ARM + 0.3) * 0.5 - 0.1
	log.material_override = bark()
	swing_log.add_child(log)
	# Rope lashings where the log meets the post and near its free end, and a short branch stub.
	for at in [0.1, SWING_ARM - 0.25]:
		var lash := MeshInstance3D.new()
		var ring := CylinderMesh.new()
		ring.top_radius = SWING_THICKNESS * 0.5 + 0.015
		ring.bottom_radius = SWING_THICKNESS * 0.5 + 0.015
		ring.height = 0.1
		ring.radial_segments = 24
		lash.mesh = ring
		lash.rotation_degrees.z = 90.0
		lash.position.x = at
		lash.material_override = paint(Color("#d6b46a"), 0.9)
		swing_log.add_child(lash)
	var stub := MeshInstance3D.new()
	var branch := CylinderMesh.new()
	branch.top_radius = 0.04
	branch.bottom_radius = 0.06
	branch.height = 0.22
	stub.mesh = branch
	stub.rotation_degrees = Vector3(35.0, 0.0, 0.0)
	stub.position = Vector3(SWING_ARM * 0.55, 0.14, 0.0)
	stub.material_override = bark()
	swing_log.add_child(stub)


func _make_drop_log() -> void:
	var root := Node3D.new()
	root.position = DROP_AT
	add_child(root)
	var rope_colour := paint(Color("#6e5236"), 0.95)
	# A wooden frame over the path: two posts and a beam, lashed at the corners.
	for side in [-FRAME_HALF, FRAME_HALF]:
		var leg := MeshInstance3D.new()
		var trunk := CylinderMesh.new()
		trunk.top_radius = 0.12
		trunk.bottom_radius = 0.16
		trunk.height = 5.2
		trunk.radial_segments = 20
		leg.mesh = trunk
		leg.position = Vector3(side, 2.6, 0.0)
		leg.material_override = bark()
		root.add_child(leg)
		var lash := MeshInstance3D.new()
		var ring := CylinderMesh.new()
		ring.top_radius = 0.15
		ring.bottom_radius = 0.15
		ring.height = 0.1
		lash.mesh = ring
		lash.position = Vector3(side, 4.9, 0.0)
		lash.material_override = rope_colour
		root.add_child(lash)
	var beam := MeshInstance3D.new()
	var beam_log := CylinderMesh.new()
	beam_log.top_radius = 0.13
	beam_log.bottom_radius = 0.13
	beam_log.height = FRAME_HALF * 2.0 + 0.4
	beam_log.radial_segments = 20
	beam.mesh = beam_log
	beam.rotation_degrees.z = 90.0
	beam.position = Vector3(0.0, 5.1, 0.0)
	beam.material_override = bark()
	root.add_child(beam)
	var plate := MeshInstance3D.new()
	var slab := CylinderMesh.new()
	slab.top_radius = DROP_RADIUS + 0.12
	slab.bottom_radius = DROP_RADIUS + 0.16
	slab.height = 0.07
	slab.radial_segments = 40
	plate.mesh = slab
	plate.position.y = 0.035
	var slab_stone := ShaderMaterial.new()
	slab_stone.shader = load("res://rock.gdshader")
	slab_stone.set_shader_parameter(&"base", Color(0.62, 0.55, 0.52))
	plate.material_override = slab_stone
	root.add_child(plate)
	drop_log = Node3D.new()
	root.add_child(drop_log)
	# The dropping log lies across the path, a little wider than the stone it slams down on.
	var head := MeshInstance3D.new()
	var log := CylinderMesh.new()
	log.top_radius = 0.2
	log.bottom_radius = 0.2
	log.height = 1.2
	log.radial_segments = 32
	head.mesh = log
	head.rotation_degrees.z = 90.0
	head.material_override = bark()
	drop_log.add_child(head)
	# The ropes: two, one near each end of the log, tied to the beam. Their height follows the log.
	ropes = Node3D.new()
	for side in [-0.42, 0.42]:
		var rope := MeshInstance3D.new()
		var line := CylinderMesh.new()
		line.top_radius = 0.016
		line.bottom_radius = 0.016
		line.height = 1.0
		line.radial_segments = 8
		rope.mesh = line
		rope.position = Vector3(side, 0.5, 0.0)
		rope.material_override = rope_colour
		ropes.add_child(rope)
	root.add_child(ropes)
	drop_log.position.y = DROP_REST
