class_name Traveller
extends CharacterBody3D
## The player's plush. It starts out in the fog, cold, and the player walks it into the firelight with WASD or the arrow keys, then sits it
## down on the log with Space (or E). The body is a CharacterBody3D with a tiny collision shape at its middle, so the lesson's Area3D
## sees it cross the edge of the clearing at exactly that point. The Walker child decides how the plush carries itself.

enum State { FREE, SITTING, SEATED }

const SPEED := 1.05
const ACCELERATION := 6.0
const TURN_RATE := 8.0
## How close to the seat it has to be to sit, and how long it takes to settle on the log.
const SEAT_REACH := 1.5
const SIT_SECONDS := 1.5

var walker: Walker
var state := State.FREE
## Set by the lesson's Area3D while the traveller is inside the clearing.
var warm := false
var sit_clock := 0.0
var from_position := Vector3.ZERO
var heading := 0.0
var speed_now := 0.0


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var point := SphereShape3D.new()
	point.radius = 0.05
	shape.shape = point
	shape.position = Vector3(0.0, 0.5, 0.0)
	add_child(shape)
	walker = preload("res://walker.tscn").instantiate()
	add_child(walker)
	reset()


func reset() -> void:
	state = State.FREE
	warm = false
	sit_clock = 0.0
	velocity = Vector3.ZERO
	speed_now = 0.0
	global_position = Scenery.TRAVELLER_START
	var to_camp := Scenery.TRAIL_END - Scenery.TRAVELLER_START
	heading = atan2(to_camp.x, to_camp.z)
	walker.rotation.y = heading
	walker.reset_pose()


func seat() -> Vector3:
	return Scenery.seat_position(Scenery.SEAT_TRAVELLER)


func _physics_process(delta: float) -> void:
	match state:
		State.FREE:
			var wish := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
			var goal := Vector3(wish.x, 0.0, wish.y) * SPEED
			velocity = velocity.move_toward(goal, ACCELERATION * delta * SPEED)
			move_and_slide()
			speed_now = velocity.length()
			if speed_now > 0.1:
				heading = lerp_angle(heading, atan2(velocity.x, velocity.z), 1.0 - exp(-TURN_RATE * delta))
			walker.rotation.y = heading
			var step_to_seat := Vector2(seat().x - global_position.x, seat().z - global_position.z)
			if Input.is_action_just_pressed(&"sit") and step_to_seat.length() <= SEAT_REACH:
				state = State.SITTING
				sit_clock = 0.0
				from_position = global_position
		State.SITTING:
			sit_clock += delta
			var t := clampf(sit_clock / SIT_SECONDS, 0.0, 1.0)
			var eased := t * t * (3.0 - 2.0 * t)
			global_position = from_position.lerp(seat(), eased)
			walker.rotation.y = lerp_angle(heading, Scenery.seat_yaw(Scenery.SEAT_TRAVELLER), eased)
			speed_now = 0.0
			walker.seated = eased
			if t >= 1.0:
				state = State.SEATED
		State.SEATED:
			speed_now = 0.0
			walker.seated = 1.0
	walker.step(delta, warm, speed_now / SPEED)
