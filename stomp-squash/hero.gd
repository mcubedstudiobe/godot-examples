class_name Hero
extends CharacterBody3D
## The player: a plush hopping along the course on an axis-locked CharacterBody3D, seen from the side. It reads the keyboard
## through input actions (move_left, move_right, jump), moves, and hands every touch with an enemy to the lesson (stomp.gd),
## together with the speed it was falling at and the contact's normal. What a touch means is decided there, not here.
## The plush sits under a Visual node; nothing here scales a collision shape.

signal jumped
signal landed

const RUN_SPEED := 4.2
const RUN_ACCEL := 40.0
const AIR_ACCEL := 22.0
const JUMP_SPEED := 7.0
const GRAVITY := 22.0
## The plush is drawn this much larger than its collision capsule, so it reads on a phone.
const PLUSH_SCALE := 1.0
## How the plush stands: turned this far towards the camera as it faces its way.
const FACE_TOWARDS_CAMERA := 0.7
const CAPSULE_RADIUS := 0.31
const CAPSULE_HEIGHT := 1.14
## A touch from the side: how far and how high it throws the plush back, how long it can not steer, how long it can not be hurt again.
const KNOCK_SPEED := 3.4
const KNOCK_HOP := 3.6
const STUN_SECONDS := 0.32
const HURT_SECONDS := 1.0
const FLICKER_HZ := 7.0
## How far the arms fly up in a flinch: not so far that they cover the face.
const HURT_STARTLE := 0.55

const PLUSH_SCENE := preload("res://plush.tscn")
const LAYER_WORLD := 1
const LAYER_FOE := 2
const LAYER_HERO := 4

var stomp: Stomp
var visual := Node3D.new()
var plush: Plush
var yaw := atan2(1.0, FACE_TOWARDS_CAMERA)
var was_on_floor := false
var jump_wanted := false
var stun_left := 0.0
var hurt_left := 0.0
## True when the last move ended standing on the floor, a leaf or the log (not on an enemy).
var on_world := false
var lean_goal := 0.0
## The speed the plush was falling at when it last hit something (the lesson's first test), kept for the logs.
var last_fall_speed := 0.0
var last_normal := Vector3.ZERO


func _ready() -> void:
	axis_lock_linear_z = true
	collision_layer = LAYER_HERO
	collision_mask = LAYER_WORLD | LAYER_FOE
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
	_no_cast_shadow(plush)
	_build_blob_shadow()


## Back to a standing start at a point, with nothing remembered.
func respawn(at: Vector3) -> void:
	position = at
	# The physics body takes a moved position at the next step; an enemy that was next to the old spot must not still meet the
	# plush there.
	force_update_transform()
	velocity = Vector3.ZERO
	was_on_floor = false
	jump_wanted = false
	stun_left = 0.0
	hurt_left = 0.0
	lean_goal = 0.0
	yaw = atan2(1.0, FACE_TOWARDS_CAMERA)
	plush.rotation.y = yaw
	plush.motion.reset()
	plush.tint.set_shader_parameter(&"hurt", 0.0)
	plush.mouth_now = Vector3.ZERO
	plush.update_mouth()


func _unhandled_input(event: InputEvent) -> void:
	# A press is remembered until the next physics tick uses it, so a tick that never runs (the game held for a few frames) cannot lose it.
	if event.is_action_pressed(&"jump"):
		jump_wanted = true


func _physics_process(delta: float) -> void:
	var steer := Input.get_axis(&"move_left", &"move_right")
	if stun_left > 0.0:
		steer = 0.0
		jump_wanted = false
		stun_left -= delta
	if jump_wanted and on_world:
		velocity.y = JUMP_SPEED
		plush.jump_started()
		jumped.emit()
	jump_wanted = false
	velocity.y -= GRAVITY * delta
	var accel := RUN_ACCEL if is_on_floor() else AIR_ACCEL
	if stun_left <= 0.0:
		velocity.x = move_toward(velocity.x, steer * RUN_SPEED, accel * delta)
	velocity.z = 0.0
	# The speed the plush is falling at is gone once move_and_slide has stopped it, so the lesson's test takes it first.
	var fall_speed := velocity.y
	move_and_slide()
	on_world = false
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var foe := hit.get_collider() as Foe
		if foe == null and hit.get_normal().y > 0.7:
			on_world = true
		if foe != null:
			last_fall_speed = fall_speed
			last_normal = hit.get_normal()
			stomp.touched(foe, hit.get_normal(), fall_speed)
	# Standing on an enemy's head is not the ground: only the floor, a leaf or the log end a chain.
	if on_world:
		stomp.grounded()
		if not was_on_floor:
			landed.emit()
	was_on_floor = on_world
	if absf(steer) > 0.1:
		var target := atan2(signf(steer), FACE_TOWARDS_CAMERA)
		yaw = lerp_angle(yaw, target, 0.25)
		plush.rotation.y = yaw
	plush.drive(is_on_floor(), velocity.x, velocity.y, delta)
	_react(delta)


## The side touch hurts: a knock back and a hop, a moment it can not steer, and a flinch that keeps the plush readable.
func hurt(away: float) -> void:
	if hurt_left > 0.0:
		return
	hurt_left = HURT_SECONDS
	stun_left = STUN_SECONDS
	velocity = Vector3(away * KNOCK_SPEED, KNOCK_HOP, 0.0)
	plush.motion.startle_goal = HURT_STARTLE
	plush.shiver(0.8)
	plush.mouth_now = Vector3(0.55, 0.34, 0.4)
	plush.update_mouth()
	lean_goal = -16.0


func _react(delta: float) -> void:
	var motion := plush.motion
	if hurt_left > 0.0:
		hurt_left -= delta
		var flicker := 0.5 + 0.5 * sin((HURT_SECONDS - hurt_left) * TAU * FLICKER_HZ)
		plush.tint.set_shader_parameter(&"hurt", flicker * clampf(hurt_left * 3.0, 0.0, 1.0))
		if hurt_left < HURT_SECONDS - STUN_SECONDS:
			motion.startle_goal = 0.0
			lean_goal = 0.0
			plush.mouth_now = Vector3.ZERO
			plush.update_mouth()
	else:
		plush.tint.set_shader_parameter(&"hurt", 0.0)
	motion.lean = lerpf(motion.lean, lean_goal, minf(1.0, delta * 14.0))
	# The face stays toward the camera in every action: the head turns the rest of the way round.
	motion.look_yaw = clampf(rad_to_deg(yaw) * -0.35, -40.0, 40.0)


## The plush casts no hard shadow of its own: a soft round blob under the feet stands in for it.
func _no_cast_shadow(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_no_cast_shadow(child)


func _build_blob_shadow() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0, 0, 0, 1))
	gradient.set_color(1, Color(0, 0, 0, 0))
	gradient.add_point(0.4, Color(0, 0, 0, 0.7))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 128
	texture.height = 128
	var blob := Decal.new()
	blob.texture_albedo = texture
	blob.size = Vector3(1.5, 3.2, 1.5)
	blob.position.y = 0.2 - blob.size.y * 0.5
	blob.lower_fade = 2.5
	blob.modulate = Color(0.02, 0.01, 0.0, 0.6)
	add_child(blob)
