class_name Jumper
extends CharacterBody3D
## The plush ringmaster, seen from the side on an axis-locked CharacterBody3D. It runs and hops from the keyboard (move_left,
## move_right, jump), falls under one constant gravity and does nothing else on its own; the jump pad (jump_pad.gd) decides
## what a landing on it means. The plush sits under a Visual node: squash and stretch scale that node and never the collision
## capsule. When it lands on the high ledge, with the finishing touches on, it throws its arms out in a "ta-da".

signal landed(support: Object, impact: float)
signal took_off

const RUN_SPEED := 3.2
const RUN_ACCEL := 30.0
const AIR_ACCEL := 14.0
const HOP_SPEED := 6.0
## The one gravity. The jump pad's arc is this and nothing else.
const GRAVITY := 12.0
## The plush is drawn this much larger than its collision capsule, so it reads on a phone.
const PLUSH_SCALE := 1.1
## How the plush stands: turned this far towards the camera as it faces its way.
const FACE_TOWARDS_CAMERA := 1.0
const CAPSULE_RADIUS := 0.34
const CAPSULE_HEIGHT := 1.25
## How fast the feet come back up from a surface that gave under them, metres a second.
## Seconds the model takes to come back to the body after the pad lets go. The return is eased at both ends, so the feet never
## move faster than the launch itself plus a gentle extra.
const GIVE_RETURN_SECONDS := 0.4

const POSE_RATE := 12.0
const HAT_EVERY_SECONDS := 3.2
const HAT_SECONDS := 1.5
const TADA_SECONDS := 1.7
const TADA_DELAY_SECONDS := 0.14
## The paws, in the plush's own space: at its sides, up at the hat brim, and flung out for the ta-da.
const REST_L := Vector3(0.4, 0.52, 0.14)
const REST_R := Vector3(-0.4, 0.52, 0.14)
const HAT_L := Vector3(0.3, 1.25, 0.16)
const TADA_L := Vector3(0.82, 1.18, 0.1)
const TADA_R := Vector3(-0.82, 1.18, 0.1)

const PLUSH_SCENE := preload("res://plush.tscn")
const LAYER_WORLD := 1
const LAYER_JUMPER := 2

var steps := Steps.new()
var visual := Node3D.new()
var plush: Plush
var hat: Node3D
var hat_tilt := 0.0
## Squash: 0 at rest, up to 1 flat; below zero it is stretched. Only the Visual shows it.
var squash := 0.0
## How far the surface under the feet has sunk (zero or below): the model rides it while the body stays put.
## Set when the plush leaves the ground this tick (a hop or the pad's launch): the rest of the tick steers it as airborne, so the
## ground's steering never takes a bite out of the launch velocity.
var left_ground := false
## The height of the pad's skin under the plush's feet (or -INF when it is not over the pad). The model's feet never sink below it,
## so a skin that snaps up faster than the plush leaves carries the feet along instead of passing through them.
var skin_surface := -INF
var give := 0.0
var give_from := 0.0
var give_time := 0.0
## The pad has this plush in hand: it cannot steer.
var locked := false
var riding := false
var jumps := 0
var yaw := atan2(1.0, FACE_TOWARDS_CAMERA)
var idle_time := 0.0
var tada_left := 0.0
var tada_wait := 0.0
var land_tween: Tween
var support: Object
var fall_speed := 0.0


func _ready() -> void:
	axis_lock_linear_z = true
	collision_layer = LAYER_JUMPER
	collision_mask = LAYER_WORLD
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = CAPSULE_RADIUS
	capsule.height = CAPSULE_HEIGHT
	shape.shape = capsule
	shape.position.y = CAPSULE_HEIGHT * 0.5
	add_child(shape)
	visual.name = &"Visual"
	add_child(visual)
	plush = PLUSH_SCENE.instantiate()
	plush.scale = Vector3.ONE * PLUSH_SCALE
	plush.rotation.y = yaw
	visual.add_child(plush)
	_make_hat()
	plush.motion.thumb_l = Vector3.UP
	plush.motion.thumb_r = Vector3.UP
	plush.motion.elbow_l = Vector3(0.6, -1.0, -0.4)
	plush.motion.elbow_r = Vector3(-0.6, -1.0, -0.4)
	_reset_pose()


func _make_hat() -> void:
	hat = Hat.make_top_hat()
	plush.add_child(hat)
	hat.position = Vector3(0.0, 1.2, -0.03)
	hat.rotation_degrees = Vector3(-8.0, 0.0, 0.0)
	plush.motion.follow(&"DEF-head", hat)


## Back to a standing start at a point, with nothing remembered.
func respawn(at: Vector3) -> void:
	position = at
	velocity = Vector3.ZERO
	if land_tween != null:
		land_tween.kill()
	land_tween = null
	squash = 0.0
	give = 0.0
	give_from = 0.0
	give_time = 0.0
	skin_surface = -INF
	locked = false
	riding = false
	jumps = 0
	support = null
	fall_speed = 0.0
	visual.transform = Transform3D.IDENTITY
	yaw = atan2(1.0, FACE_TOWARDS_CAMERA)
	plush.rotation.y = yaw
	if hat != null:
		_reset_pose()


func _reset_pose() -> void:
	idle_time = 0.0
	tada_left = 0.0
	tada_wait = 0.0
	hat_tilt = 0.0
	plush.motion.reset()
	plush.motion.hand_l = REST_L
	plush.motion.hand_r = REST_R
	plush.mouth_now = Vector3.ZERO
	plush.update_mouth()
	_apply_hat_tilt()


## One physics tick: steer, fall, move, and land.
func _physics_process(delta: float) -> void:
	var was_on_floor := is_on_floor() and not left_ground
	left_ground = false
	var move := 0.0 if locked else Input.get_axis(&"move_left", &"move_right")
	if not locked and was_on_floor and Input.is_action_just_pressed(&"jump"):
		velocity.y = HOP_SPEED
		liftoff()
	velocity.y -= GRAVITY * delta
	if locked:
		velocity.x = 0.0
	elif was_on_floor:
		velocity.x = move_toward(velocity.x, move * RUN_SPEED, RUN_ACCEL * delta)
	elif move != 0.0:
		velocity.x = move_toward(velocity.x, move * RUN_SPEED, AIR_ACCEL * delta)
	velocity.z = 0.0
	# The speed we hit the ground at is gone once move_and_slide has stopped us, so take it first.
	fall_speed = -velocity.y
	move_and_slide()
	if is_on_floor() and not was_on_floor:
		support = get_last_slide_collision().get_collider()
		_land(fall_speed)
	if absf(velocity.x) > 0.3 and tada_left <= 0.0 and tada_wait <= 0.0:
		yaw = lerp_angle(yaw, atan2(signf(velocity.x), FACE_TOWARDS_CAMERA), 0.25)
	plush.drive(is_on_floor(), velocity.x, velocity.y, jumps, delta)
	_pose(delta)
	_shape_visual(delta)


func liftoff() -> void:
	jumps += 1
	left_ground = true
	took_off.emit()


func _land(impact: float) -> void:
	landed.emit(support, impact)
	if steps.shape and impact > 2.0 and not riding:
		var amount := minf(impact * 0.03, 0.26)
		if land_tween != null:
			land_tween.kill()
		land_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		land_tween.tween_property(self, "squash", amount, 0.06).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		land_tween.tween_property(self, "squash", 0.0, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if steps.finish and support != null and support.has_meta(&"ledge") and support.get_meta(&"ledge") == &"high":
		tada_wait = TADA_DELAY_SECONDS


## Scale the Visual, never the body: flat and wide while squashed, long and thin while stretched, always the same volume.
func _shape_visual(delta: float) -> void:
	var tall := 1.0 - squash
	var wide := 1.0 / sqrt(maxf(tall, 0.2))
	visual.basis = Basis.from_scale(Vector3(wide, tall, wide))
	# The surface under the feet has given, and the feet leave it: the model rides it down, and comes back to the body once
	# the pad lets go. The model's feet are never put through the surface.
	if riding:
		give_from = give
		give_time = 0.0
	elif give != 0.0:
		give_time += delta
		give = give_from * (1.0 - smoothstep(0.0, 1.0, give_time / GIVE_RETURN_SECONDS))
		if give_time >= GIVE_RETURN_SECONDS:
			give = 0.0
	visual.position.y = minf(maxf(give, skin_surface - global_position.y), 0.0)


## The idle and the ta-da: the paws, the head, the eyes and the hat, all on top of the clips.
func _pose(delta: float) -> void:
	var motion := plush.motion
	var goal_l := REST_L
	var goal_r := REST_R
	var goal_blend := 0.0
	var goal_stretch := PlushMotion.REACH_STRETCH
	var goal_pitch := 0.0
	var goal_mouth := Vector3.ZERO
	var goal_hat := 0.0
	var goal_yaw := yaw
	var still := is_on_floor() and absf(velocity.x) < 0.2 and not locked
	if tada_wait > 0.0:
		tada_wait -= delta
		if tada_wait <= 0.0:
			tada_left = TADA_SECONDS
	if tada_left > 0.0:
		tada_left -= delta
		var t := 1.0 - tada_left / TADA_SECONDS
		var up := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.82, 1.0, t))
		goal_blend = up
		goal_l = REST_L.lerp(TADA_L, up)
		goal_r = REST_R.lerp(TADA_R, up)
		goal_stretch = lerpf(PlushMotion.REACH_STRETCH, 1.9, up)
		goal_pitch = -7.0 * up
		goal_mouth = Vector3(0.13, 0.055, 0.7) * up
		goal_yaw = 0.0
		goal_hat = -6.0 * up
		idle_time = 0.0
	elif still:
		idle_time += delta
		var since := idle_time - HAT_EVERY_SECONDS
		if since >= 0.0 and since < HAT_SECONDS:
			var t := since / HAT_SECONDS
			# The paw goes up, nudges the brim twice and comes down; the hat is crooked until the second nudge.
			var up := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.8, 1.0, t))
			goal_blend = up
			goal_l = REST_L.lerp(HAT_L + Vector3(0.0, 0.03 * sin(t * 18.0), 0.0), up)
			goal_stretch = lerpf(PlushMotion.REACH_STRETCH, 3.0, up)
			goal_hat = 14.0 * (1.0 - smoothstep(0.45, 0.75, t)) * smoothstep(0.0, 0.1, t)
			goal_pitch = -3.0 * up
		elif since >= HAT_SECONDS:
			idle_time = 0.0
	else:
		idle_time = 0.0
	var k := 1.0 - exp(-POSE_RATE * delta)
	motion.arm_blend = lerpf(motion.arm_blend, goal_blend, k)
	motion.hand_l = motion.hand_l.lerp(goal_l, k)
	motion.hand_r = motion.hand_r.lerp(goal_r, k)
	motion.arm_stretch = lerpf(motion.arm_stretch, goal_stretch, k)
	motion.pitch = lerpf(motion.pitch, goal_pitch, k)
	plush.mouth_now = plush.mouth_now.lerp(goal_mouth, 1.0 - exp(-16.0 * delta))
	plush.update_mouth()
	hat_tilt = lerpf(hat_tilt, goal_hat, 1.0 - exp(-9.0 * delta))
	_apply_hat_tilt()
	if tada_left > 0.0:
		yaw = lerp_angle(yaw, goal_yaw, 1.0 - exp(-10.0 * delta))
	plush.rotation.y = yaw


func _apply_hat_tilt() -> void:
	if hat != null:
		(hat.get_child(0) as Node3D).rotation_degrees = Vector3(hat_tilt, 0.0, hat_tilt * 0.35)
