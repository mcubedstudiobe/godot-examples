class_name Foe
extends CharacterBody3D
## A small plush enemy in a pinecone helmet, waddling back and forth on its own bit of the course. The plush sits under a
## Visual node whose origin is at its feet: the lesson flattens that node (stomp.gd) and nothing else, so the collision capsule
## never changes. An enemy never dances: it waddles, glares when it is bumped, and pops back up indignant after a stomp.

enum State { WALK, WARY, SQUASHED, GONE }

const WALK_SPEED := 0.62
const GRAVITY := 22.0
const PLUSH_SCALE := 0.7
const FACE_TOWARDS_CAMERA := 0.7
## The capsule reaches to the top of the helmet, which is the head the player lands on.
const CAPSULE_RADIUS := 0.28
const CAPSULE_HEIGHT := 1.02
const WADDLE_HZ := 2.6
const WADDLE_SHARE := 0.55
## How long it stands and glares after it pops back up, and after it bumps the player.
const GLARE_SECONDS := 0.9
## An enemy that vanished (the plain steps) comes back this long after, growing in over APPEAR_SECONDS.
const RESPAWN_SECONDS := 3.2
const APPEAR_SECONDS := 0.35
## The pop back up: a quick overshoot of the Visual's scale and a little hop, then a glare.
const POP_SECONDS := 0.5
const POP_START := Stomp.SQUASH_REST
const HELMET_TIP_DEGREES := 70.0
const HELMET_TIP_RATE := 9.0
const HELMET_TIP_SHIFT := Vector3(0.0, 0.04, -0.16)
const POP_HOP := 0.16

const PLUSH_SCENE := preload("res://plush.tscn")
const HELMET_SHADER := preload("res://pinecone.gdshader")

var stomp: Stomp
var visual := Node3D.new()
var plush: Plush
var helmet := Node3D.new()
## 0 to 1: how far the helmet is knocked back off the face.
var helmet_tip := 0.0
var state := State.WALK
var home := Vector3.ZERO
var patrol := 0.5
var dir := 1.0
var yaw := 0.0
var dye := Color.WHITE
var walk_clock := 0.0
var glare_left := 0.0
var squash_tween: Tween
var tween: Tween
## Where this one stands in the list (the logs name it).
var slot := 0
var hop := 0.0


func setup(slot_index: int, at: Vector3, half_range: float, start_dir: float, dye_colour: Color) -> Foe:
	slot = slot_index
	home = at
	patrol = half_range
	dir = start_dir
	dye = dye_colour
	return self


func _ready() -> void:
	axis_lock_linear_z = true
	collision_layer = Hero.LAYER_FOE
	collision_mask = Hero.LAYER_WORLD | Hero.LAYER_HERO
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
	visual.add_child(plush)
	plush.set_dye(dye, 0.85)
	_no_cast_shadow(plush)
	_make_helmet()
	reset()


## Back to where it began: walking, whole, and solid.
func reset() -> void:
	kill_tweens()
	state = State.WALK
	position = home
	velocity = Vector3.ZERO
	visual.position = Vector3.ZERO
	visual.scale = Vector3.ONE
	visible = true
	collision_layer = Hero.LAYER_FOE
	walk_clock = float(slot) * 1.3
	glare_left = 0.0
	hop = 0.0
	yaw = atan2(dir, FACE_TOWARDS_CAMERA)
	plush.rotation.y = yaw
	if plush.motion != null:
		plush.motion.reset()
	plush.mouth_now = Vector3.ZERO
	plush.update_mouth()
	helmet.visible = true
	helmet_tip = 0.0


func kill_tweens() -> void:
	if squash_tween != null:
		squash_tween.kill()
		squash_tween = null
	if tween != null:
		tween.kill()
		tween = null


func _physics_process(delta: float) -> void:
	if state == State.GONE or state == State.SQUASHED:
		velocity.x = 0.0
		velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
		move_and_slide()
		return
	var walking := state == State.WALK
	if state == State.WARY:
		glare_left -= delta
		if glare_left <= 0.0:
			state = State.WALK
			_calm()
	velocity.x = dir * WALK_SPEED if walking else 0.0
	velocity.y -= GRAVITY * delta
	move_and_slide()
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var other := hit.get_collider() as Hero
		if other != null:
			# This enemy walked into the player. The normal here is the player's surface, so it is turned round to be the enemy's.
			stomp.touched(self, -hit.get_normal(), other.velocity.y)
	if walking:
		if is_on_wall() or (dir > 0.0 and position.x >= home.x + patrol) or (dir < 0.0 and position.x <= home.x - patrol):
			dir = -dir
		walk_clock += delta * WADDLE_HZ * TAU
		plush.waddle(WADDLE_SHARE, delta)
		plush.motion.roll = sin(walk_clock) * 7.0
		plush.motion.twist = cos(walk_clock) * 4.0
		plush.motion.shift = Vector3.ZERO
	else:
		plush.waddle(0.0, delta)
		plush.motion.roll = lerpf(plush.motion.roll, 0.0, minf(1.0, delta * 10.0))
		plush.motion.twist = lerpf(plush.motion.twist, 0.0, minf(1.0, delta * 10.0))
	var goal := atan2(dir, FACE_TOWARDS_CAMERA) if walking else atan2(dir, 1.6)
	yaw = lerp_angle(yaw, goal, 0.2)
	plush.rotation.y = yaw


## The player bumped into this enemy from the side: it stops and glares for a moment, turned toward the player.
func glare_at(player_x: float) -> void:
	if state != State.WALK:
		return
	state = State.WARY
	dir = signf(player_x - position.x) if absf(player_x - position.x) > 0.01 else dir
	glare_left = GLARE_SECONDS
	plush.motion.lid = 0.5
	plush.mouth_now = Vector3(0.42, 0.14, 0.0)
	plush.update_mouth()


## The enemy vanishes (the steps before the squash): gone at once, and back after a while.
func vanish() -> void:
	kill_tweens()
	state = State.GONE
	collision_layer = 0
	visible = false
	tween = create_tween()
	tween.tween_interval(RESPAWN_SECONDS)
	tween.tween_callback(appear)


func appear() -> void:
	state = State.WALK
	visible = true
	collision_layer = Hero.LAYER_FOE
	visual.scale = Vector3(0.05, 0.05, 0.05)
	_calm()
	tween = create_tween()
	tween.tween_property(visual, "scale", Vector3.ONE, APPEAR_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## After the flat spell the enemy pops back up: the Visual springs back past its full size and settles, a little hop under it,
## and it stands there glaring, indignant, before it waddles on.
func pop_up() -> void:
	if state != State.SQUASHED:
		return
	state = State.WARY
	glare_left = GLARE_SECONDS
	collision_layer = Hero.LAYER_FOE
	visual.scale = POP_START
	plush.motion.lid = 0.55
	plush.motion.wobble = 1.0
	plush.mouth_now = Vector3(0.42, 0.14, 0.0)
	plush.update_mouth()
	tween = create_tween()
	tween.tween_property(visual, "scale", Vector3.ONE, POP_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var up := create_tween()
	squash_tween = up
	up.tween_property(self, "hop", POP_HOP, POP_SECONDS * 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	up.tween_property(self, "hop", 0.0, POP_SECONDS * 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _process(delta: float) -> void:
	visual.position.y = hop
	# A flattened enemy has its helmet knocked back off its face, so the face is still read; it settles back as it pops up.
	helmet_tip = move_toward(helmet_tip, 1.0 if state == State.SQUASHED else 0.0, delta * HELMET_TIP_RATE)
	plush.motion.rider_extra[0] = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-HELMET_TIP_DEGREES) * helmet_tip), HELMET_TIP_SHIFT * helmet_tip)
	plush.update_mouth()


func _calm() -> void:
	plush.motion.lid = 0.0
	plush.mouth_now = Vector3.ZERO
	plush.update_mouth()


## The helmet: a pinecone, built from a profile spun round the vertical and painted with overlapping scales, riding on the head.
func _make_helmet() -> void:
	var profile := PackedVector2Array([
		Vector2(0.0, -0.03), Vector2(0.43, -0.03), Vector2(0.5, 0.04), Vector2(0.52, 0.14), Vector2(0.48, 0.25), Vector2(0.4, 0.35),
		Vector2(0.29, 0.43), Vector2(0.17, 0.5), Vector2(0.07, 0.55), Vector2(0.0, 0.57),
	])
	var shell := MeshInstance3D.new()
	shell.mesh = Lathe.mesh(profile, 40, true)
	var material := ShaderMaterial.new()
	material.shader = HELMET_SHADER
	shell.material_override = material
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	helmet.add_child(shell)
	add_child(helmet)
	helmet.position = Vector3(0.0, 0.96, -0.02)
	helmet.rotation = Vector3(deg_to_rad(-4.0), 0.0, 0.0)
	plush.motion.follow(&"DEF-head", helmet)


func _no_cast_shadow(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_no_cast_shadow(child)
