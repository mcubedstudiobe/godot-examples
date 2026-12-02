class_name Skater
extends Node3D
## The player: a plush on roller skates, racing down the boardwalk toward the camera. It cruises at top speed by itself; hold S (or the down arrow) to brake and it
## slows to a stop, let go and it pushes off and builds back up. The speed is the one number the speed lines read. Its position is the distance travelled along
## the pier, so a run repeats exactly.

## The plush's height on its skates, in metres.
const HEIGHT := 1.2
const TOP_SPEED := 11.0
const PUSH := 5.5
const BRAKE := 9.0

var hero: Hero
## Metres along the pier and metres a second.
var distance := 0.0
var speed := TOP_SPEED
## Whether the brake is held.
var braking := false


func _ready() -> void:
	hero = preload("res://hero.tscn").instantiate()
	hero.rotation.y = PI
	add_child(hero)
	reset()


func reset() -> void:
	distance = 0.0
	speed = TOP_SPEED
	braking = false
	position = Vector3.ZERO
	hero.reset_pose()


func _process(delta: float) -> void:
	braking = Input.is_action_pressed(&"brake")
	if braking:
		speed = move_toward(speed, 0.0, BRAKE * delta)
	else:
		speed = move_toward(speed, TOP_SPEED, PUSH * delta)
	distance += speed * delta
	position = Vector3(0.0, 0.0, -distance)
	hero.step(delta, speed, braking)
