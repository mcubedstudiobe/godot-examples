class_name Thief
extends CharacterBody3D
## The thief: a plush running off with a loaf. It is driven by the keys (move_left, move_right, move_up, move_down, and sneak to
## tiptoe) and by nothing else, in world directions that do not depend on the camera. Bakers and stalls stop it.

const SPEED := 3.9
const SNEAK_SPEED := 1.8
const ACCEL := 26.0
const CAPSULE_RADIUS := 0.4
const CAPSULE_HEIGHT := 1.7
const LAYER_WORLD := 1
const LAYER_THIEF := 2
const LAYER_BAKER := 4

## Set when the bakers have cornered it: it stops running and holds the loaf out.
var caught := false


func _ready() -> void:
	collision_layer = LAYER_THIEF
	collision_mask = LAYER_WORLD | LAYER_BAKER
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = CAPSULE_RADIUS
	capsule.height = CAPSULE_HEIGHT
	shape.shape = capsule
	shape.position.y = CAPSULE_HEIGHT * 0.5
	add_child(shape)


func reset(at: Vector3) -> void:
	position = at
	velocity = Vector3.ZERO
	caught = false


func _physics_process(delta: float) -> void:
	var steer := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var top := SNEAK_SPEED if Input.is_action_pressed(&"sneak") else SPEED
	if caught:
		steer = Vector2.ZERO
	var want := Vector3(steer.x, 0.0, steer.y) * top
	velocity = velocity.move_toward(want, ACCEL * delta)
	move_and_slide()
