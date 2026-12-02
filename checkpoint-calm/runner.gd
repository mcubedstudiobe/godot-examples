class_name Runner
extends CharacterBody3D
## The player's body. Hold W (or the up arrow) to run along the path, S (or the down arrow) to duck, Space to hop, E to sit down on the landing's step
## once it is at the lantern, X to start again from the beginning of the path. It runs, ducks and hops by the same input actions a player uses, and a
## hazard that catches it takes a bite out of its health. The body is a CharacterBody3D with a tiny collision shape at its middle, so the checkpoint's
## Area3D sees it cross the landing's edge at exactly that point. The Hero child decides how the plush carries itself.

signal knocked(source: StringName)

enum State { FREE, SITTING, SEATED }

const START := Vector3(0.0, 0.0, -8.6)
const SPEED := 3.3
const DUCK_SPEED := 2.1
const ACCELERATION := 14.0
const HOP_SPEED := 3.4
const GRAVITY := 11.0
## How tall the plush stands and how tall it is ducked, in metres, and how fast it ducks and rises.
const STAND_HEIGHT := 1.0
const DUCK_HEIGHT := 0.5
const DUCK_RATE := 14.0
## How much health each hazard takes (0 to 1), how long the stagger lasts, and the push back.
const KNOCKS := {&"pebble": 0.45, &"swing": 0.45, &"drop": 0.35}
const STAGGER_SECONDS := 0.9
const KNOCK_BACK := 1.0
## How close to the seat it has to be to sit, and how long it takes to settle.
## The plush stops running at the far side of the landing, so holding W cannot carry it off the ledge past the shrine.
const FORWARD_LIMIT_Z := 0.9
const SEAT_REACH := 2.4
const SIT_SECONDS := 1.6
## How far the plush turns from the path, in degrees, once it has stopped at the lantern: tense it stands side-on to the hazards, at ease it faces the camera.
const TENSE_TURN_DEGREES := 28.0
const EASE_TURN_DEGREES := -8.0

var hero: Hero
var hazards: Hazards
## 0 to 1. The lesson's health sweep tweens this value; the HUD reads it.
var health := 1.0
var state := State.FREE
var crouch := 0.0
var vy := 0.0
var stagger := 0.0
var invulnerable := 0.0
var sit_clock := 0.0
var from_position := Vector3.ZERO
var from_yaw := 0.0
var yaw := 0.0
var calm := 0.0
var hits: Array = []


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var point := SphereShape3D.new()
	point.radius = 0.05
	shape.shape = point
	shape.position = Vector3(0.0, 0.5, 0.0)
	add_child(shape)
	hero = preload("res://hero.tscn").instantiate()
	add_child(hero)
	reset()


func reset() -> void:
	state = State.FREE
	health = 1.0
	crouch = 0.0
	vy = 0.0
	stagger = 0.0
	invulnerable = 0.0
	sit_clock = 0.0
	yaw = 0.0
	calm = 0.0
	hits.clear()
	velocity = Vector3.ZERO
	global_position = START
	hero.rotation.y = 0.0
	hero.reset_pose()


## Back to the start of the path with the same health the game saved with, as after a fall.
func respawn() -> void:
	var keep := health
	reset()
	health = maxf(keep, 0.4)


func seat() -> Vector3:
	return Course.SEAT_AT


func _physics_process(delta: float) -> void:
	match state:
		State.FREE:
			_free(delta)
		State.SITTING:
			sit_clock += delta
			var t := clampf(sit_clock / SIT_SECONDS, 0.0, 1.0)
			var eased := t * t * (3.0 - 2.0 * t)
			global_position = from_position.lerp(seat(), eased)
			hero.rotation.y = lerp_angle(from_yaw, Course.SEAT_YAW, eased)
			hero.seated = eased
			if t >= 1.0:
				state = State.SEATED
		State.SEATED:
			hero.seated = 1.0
	hero.speed_share = 0.0 if state != State.FREE else clampf(Vector2(velocity.x, velocity.z).length() / SPEED, 0.0, 1.0)
	hero.crouch = crouch
	hero.height = global_position.y
	hero.vy = vy
	hero.stagger = stagger
	hero.calm = calm
	hero.step(delta)


func _free(delta: float) -> void:
	var on_ground := global_position.y <= 0.0 and vy <= 0.0
	crouch = move_toward(crouch, 1.0 if Input.is_action_pressed(&"duck") and on_ground else 0.0, DUCK_RATE * delta)
	var goal := 0.0
	if Input.is_action_pressed(&"run"):
		goal = lerpf(SPEED, DUCK_SPEED, crouch)
	velocity.z = move_toward(velocity.z, goal, ACCELERATION * delta)
	if stagger > 0.0:
		velocity.z = -KNOCK_BACK * stagger
	if on_ground and Input.is_action_just_pressed(&"hop"):
		vy = HOP_SPEED
	vy -= GRAVITY * delta
	velocity.y = vy
	move_and_slide()
	if global_position.z > FORWARD_LIMIT_Z:
		global_position.z = FORWARD_LIMIT_Z
		velocity.z = 0.0
	if global_position.y <= 0.0:
		global_position.y = 0.0
		vy = 0.0
	stagger = maxf(stagger - delta / STAGGER_SECONDS, 0.0)
	invulnerable = maxf(invulnerable - delta, 0.0)
	if invulnerable <= 0.0:
		var height := lerpf(STAND_HEIGHT, DUCK_HEIGHT, crouch)
		var source := hazards.touching(global_position, height)
		if source != &"":
			_knock(source)
	# Stopped at the lantern, it stands turned a little from the path: side-on to the hazards while tense, to the camera when at ease.
	var moving := Vector2(velocity.x, velocity.z).length() > 0.1
	var want_yaw := 0.0
	if not moving and global_position.z > Course.LANDING_AT.z - 1.0:
		want_yaw = deg_to_rad(lerpf(TENSE_TURN_DEGREES, EASE_TURN_DEGREES, calm))
	yaw = lerp_angle(yaw, want_yaw, 1.0 - exp(-5.0 * delta))
	hero.rotation.y = yaw
	var to_seat := Vector2(seat().x - global_position.x, seat().z - global_position.z)
	if Input.is_action_just_pressed(&"sit") and to_seat.length() <= SEAT_REACH and global_position.z > Course.LANDING_AT.z - 1.5:
		state = State.SITTING
		sit_clock = 0.0
		from_position = global_position
		from_yaw = yaw


func _knock(source: StringName) -> void:
	health = maxf(health - KNOCKS[source], 0.05)
	stagger = 1.0
	invulnerable = STAGGER_SECONDS + 0.4
	hits.append(source)
	knocked.emit(source)
