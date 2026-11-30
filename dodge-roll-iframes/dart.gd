class_name Dart
extends Node3D
## A suction-cup dart. It flies in a straight line, and what it does when it arrives depends on the
## plush's hurtbox: its `Area3D` only reports a hurtbox that is `monitorable`. If the hurtbox is on, the dart
## sticks to the plush's head and wobbles. If it is off, the dart never sees the plush, flies on, and sticks
## to the wall behind.

signal hit_plush(dart: Dart)

const SHAFT := Color(1.0, 0.82, 0.25)
const CUP := Color(0.95, 0.2, 0.16)
const FINS := Color(0.15, 0.7, 0.75)
## How the dart spins in flight, in turns per second.
const SPIN := 1.6
## The wobble after it sticks: how big it starts (degrees), how fast it dies away and how fast it shakes.
const WOBBLE_DEGREES := 11.0
const WOBBLE_DECAY := 5.5
const WOBBLE_RATE := 34.0
## The plush's head, as the dart sees it: a sphere about the head bone, in metres.
## The middle of the forehead in the head bone's space (the face looks along +Z there), and the way the skin faces.
const FOREHEAD := Vector3(-0.04, 0.4, 0.4)
const FOREHEAD_NORMAL := Vector3(-0.1, 0.35, 0.93)
## The face of the stone slab behind the plush, where a dart that misses sticks.
const STOP_X := -0.85

enum State { FLYING, STICKING, ON_PLUSH, ON_WALL, FALLING, DONE }

var state := State.FLYING
var velocity := Vector3.ZERO
var age := 0.0
var wobble_clock := 99.0
var wobble_axis := Vector3.RIGHT
var area := Area3D.new()
var cup_mesh := MeshInstance3D.new()
var rest_basis := Basis.IDENTITY
## Where the dart sits in the head's own space once it has stuck, so it turns and nods with the head.
var stick_local := Transform3D.IDENTITY
var roller: Roller
var land_player := AudioStreamPlayer.new()
var rng: RandomNumberGenerator
var fall_spin := Vector3.ZERO
var rest_time := 0.0
## Set when it flew through the plush's body without a hit, and when the plush has reacted to that.
var passed_through := false
var celebrated := false


## Build the dart's parts. Its origin is the tip of the suction cup, and it points along its own -Z.
func _ready() -> void:
	var shaft := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 0.02
	tube.bottom_radius = 0.02
	tube.height = 0.4
	shaft.mesh = tube
	shaft.rotation_degrees.x = 90.0
	shaft.position.z = 0.22
	shaft.material_override = _paint(SHAFT, 0.45)
	add_child(shaft)
	cup_mesh.mesh = Lathe.mesh(PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.085, 0.03), Vector2(0.1, 0.075), Vector2(0.085, 0.082),
		Vector2(0.06, 0.05), Vector2(0.03, 0.04), Vector2(0.0, 0.045)]), 28, true)
	cup_mesh.rotation_degrees.x = 90.0
	cup_mesh.material_override = _paint(CUP, 0.3)
	add_child(cup_mesh)
	for k in 3:
		var fin := MeshInstance3D.new()
		var plate := BoxMesh.new()
		plate.size = Vector3(0.012, 0.1, 0.13)
		fin.mesh = plate
		fin.position = Vector3(0.0, 0.05, 0.36)
		fin.material_override = _paint(FINS, 0.5)
		var holder := Node3D.new()
		holder.rotation_degrees.z = k * 120.0
		holder.add_child(fin)
		add_child(holder)
	var shape := SphereShape3D.new()
	shape.radius = 0.07
	var collision := CollisionShape3D.new()
	collision.shape = shape
	area.add_child(collision)
	area.collision_layer = 0
	area.collision_mask = Roller.HURT_LAYER
	area.monitoring = true
	area.monitorable = false
	area.area_entered.connect(_on_area_entered)
	add_child(area)
	add_child(land_player)


## Fly from `from` to `to` in `seconds`, in a straight line.
func launch(from: Vector3, to: Vector3, seconds: float) -> void:
	global_position = from
	velocity = (to - from) / seconds
	look_at(from + velocity, Vector3.UP)
	rest_basis = global_basis
	state = State.FLYING


func step(delta: float) -> void:
	age += delta
	match state:
		State.FLYING:
			rotate_object_local(Vector3(0.0, 0.0, 1.0), SPIN * TAU * delta)
			global_position += velocity * delta
			if global_position.x <= STOP_X:
				_stick_to_wall()
		State.ON_PLUSH, State.ON_WALL:
			_wobble(delta)
		State.FALLING:
			velocity.y -= 9.8 * delta
			global_position += velocity * delta
			rotate_object_local(Vector3.RIGHT, fall_spin.x * delta)
			rotate_object_local(Vector3.UP, fall_spin.y * delta)
			if global_position.y <= 0.06:
				global_position.y = 0.06
				velocity = Vector3.ZERO
				state = State.DONE
		State.DONE:
			rest_time += delta


func _on_area_entered(other: Area3D) -> void:
	if state != State.FLYING or other.get_parent() is not Roller:
		return
	roller = other.get_parent()
	# The physics callback may not move a CollisionObject in the tree, so the sticking waits for the end of the tick.
	state = State.STICKING
	_stick_to_plush.call_deferred()


func _stick_to_plush() -> void:
	var head := roller.plush.motion.head_world
	# The dart sticks to the middle of the forehead, above the eyes and under the hat brim, with its shaft
	# standing straight out of the skin along the surface's normal, whichever way it came in.
	var out := (head.basis * FOREHEAD_NORMAL).normalized()
	var size := scale.x
	global_position = head * FOREHEAD
	global_basis = Basis.looking_at(-out, Vector3.UP).scaled(Vector3.ONE * size)
	stick_local = head.affine_inverse() * global_transform
	rest_basis = stick_local.basis
	state = State.ON_PLUSH
	_land()
	hit_plush.emit(self)


func _stick_to_wall() -> void:
	var dir := velocity.normalized()
	var t := (STOP_X - global_position.x) / dir.x
	global_position += dir * t
	rest_basis = global_basis
	state = State.ON_WALL
	_land()


func _land() -> void:
	wobble_clock = 0.0
	wobble_axis = global_basis.x
	land_player.stream = load("res://sounds/dart_land.wav")
	land_player.volume_db = -3.0
	land_player.pitch_scale = 0.92 + 0.16 * (rng.randf() if rng != null else 0.5)
	land_player.play()


func _wobble(delta: float) -> void:
	wobble_clock += delta
	var amp := deg_to_rad(WOBBLE_DEGREES) * exp(-WOBBLE_DECAY * wobble_clock)
	var shake := sin(wobble_clock * WOBBLE_RATE)
	var sway := Basis(Vector3.RIGHT, amp * shake) * Basis(Vector3.UP, amp * 0.6 * sin(wobble_clock * WOBBLE_RATE * 0.8 + 1.0))
	if state == State.ON_PLUSH:
		global_transform = roller.plush.motion.head_world * Transform3D(sway * stick_local.basis, stick_local.origin)
	else:
		global_basis = rest_basis * sway
	cup_mesh.scale.z = 1.0 - 0.45 * exp(-WOBBLE_DECAY * 0.7 * wobble_clock) * (1.0 - 0.3 * shake)


## The plush pulls the dart off: it comes away and drops, spinning.
func come_off(toss: Vector3) -> void:
	velocity = toss
	fall_spin = Vector3(7.0, 5.0, 0.0)
	cup_mesh.scale.z = 1.0
	state = State.FALLING


static func _paint(colour: Color, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = roughness
	return m
