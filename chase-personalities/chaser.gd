class_name Chaser
extends CharacterBody3D
## The one chase script. Every baker runs this file with its own NavigationAgent3D; the only thing that differs between a hunter,
## an interceptor and a circler is the point `target()` returns. The speed, the turning, the way round a stall and the way a
## baker stops are the same for all three.

## A baker has touched the thief.
signal touched(baker: Chaser)

enum Personality { WAIT, HUNTER, INTERCEPTOR, CIRCLER }

const SPEED := 3.4
const ACCEL := 3.5
## Slowing down is quicker than speeding up, so a baker that has arrived stops where it stands.
const BRAKE := 14.0
## The interceptor aims at where the thief will be this many seconds from now, if it keeps its velocity.
const LEAD_SECONDS := 1.0
## The circler's ring: how far from the thief it is, and how fast its point slides round, in radians a second.
const RING_RADIUS := 3.0
const RING_SLIDE := 0.9
## A baker stops this close to where it is heading, and never comes closer than STOP_DISTANCE to the thief, so it never
## covers it. It counts as touching once it is within CONTACT_DISTANCE.
const ARRIVE_DISTANCE := 0.5
const STOP_DISTANCE := 1.5
const CONTACT_DISTANCE := 1.6
## ...but only once both it and the thief are slower than this: running past a thief that is running is a miss, not a touch.
const SETTLED_SPEED := 1.2
## A touch counts again only after this long.
const TOUCH_COOLDOWN := 0.6
const CAPSULE_RADIUS := 0.45
const CAPSULE_HEIGHT := 1.7
const LAYER_BAKER := 4
const LAYER_WORLD := 1
const LAYER_THIEF := 2

var personality := Personality.HUNTER
var player: Thief
## Where a waiting baker stands.
var home := Vector3.ZERO
var ring_angle := 0.0
var agent := NavigationAgent3D.new()
## The point `target()` gave this tick, and where the path really ends (a point inside a stall ends at its nearest edge).
var goal := Vector3.ZERO
var final_goal := Vector3.ZERO
var touching := false
var cooldown := 0.0
var travelled := 0.0


func _ready() -> void:
	collision_layer = LAYER_BAKER
	collision_mask = LAYER_WORLD | LAYER_THIEF | LAYER_BAKER
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = CAPSULE_RADIUS
	capsule.height = CAPSULE_HEIGHT
	shape.shape = capsule
	shape.position.y = CAPSULE_HEIGHT * 0.5
	add_child(shape)
	agent.path_desired_distance = 0.4
	agent.target_desired_distance = ARRIVE_DISTANCE
	agent.path_max_distance = 3.0
	agent.avoidance_enabled = false
	# The baked mesh floats a little above the floor; the path is brought down to it.
	agent.path_height_offset = Plaza.MESH_FLOAT
	add_child(agent)


## Back to a standing start, with nothing remembered.
func reset(at: Vector3, kind: Personality, angle: float) -> void:
	position = at
	home = at
	velocity = Vector3.ZERO
	personality = kind
	# A waiting baker is off the field: nothing to see, nothing to bump into. It lets one baker's lesson stand alone.
	var benched := kind == Personality.WAIT
	visible = not benched
	collision_layer = 0 if benched else LAYER_BAKER
	collision_mask = 0 if benched else LAYER_WORLD | LAYER_THIEF | LAYER_BAKER
	ring_angle = angle
	touching = false
	cooldown = 0.0
	travelled = 0.0
	goal = at
	final_goal = at


## Where this baker is heading. This is the only line that changes between personalities.
func target() -> Vector3:
	match personality:
		Personality.HUNTER:
			return player.position
		Personality.INTERCEPTOR:
			return player.position + player.get_real_velocity() * LEAD_SECONDS
		Personality.CIRCLER:
			return player.position + Vector3(cos(ring_angle), 0.0, sin(ring_angle)) * RING_RADIUS
		_:
			return home


func _physics_process(delta: float) -> void:
	if personality == Personality.WAIT:
		return
	ring_angle += RING_SLIDE * delta
	# Once the thief has given up, every baker simply walks up to it.
	goal = player.position if player.caught else target()
	agent.target_position = goal
	var next := agent.get_next_path_position()
	final_goal = agent.get_final_position()
	var flat := Vector3(next.x - position.x, 0.0, next.z - position.z)
	var left := Vector3(final_goal.x - position.x, 0.0, final_goal.z - position.z).length()
	var want := Vector3.ZERO
	var apart := Vector2(player.position.x - position.x, player.position.z - position.z).length()
	if left > ARRIVE_DISTANCE and apart > STOP_DISTANCE + velocity.length_squared() / (2.0 * BRAKE) and flat.length() > 0.01:
		want = flat.normalized() * SPEED
	velocity = velocity.move_toward(want, (BRAKE if want == Vector3.ZERO else ACCEL) * delta)
	var before := position
	move_and_slide()
	travelled += position.distance_to(before)
	var near := apart < CONTACT_DISTANCE and velocity.length() < SETTLED_SPEED and player.get_real_velocity().length() < SETTLED_SPEED
	cooldown = maxf(cooldown - delta, 0.0)
	if near and not touching and cooldown <= 0.0:
		cooldown = TOUCH_COOLDOWN
		touched.emit(self)
	touching = near
