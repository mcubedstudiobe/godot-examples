class_name Hopper
extends CharacterBody3D
## A side-on hopper on an axis-locked CharacterBody3D, and every trick that gives its landings
## weight. The plush sits under a Visual node; stretch and squash scale that node and nothing else,
## so the collision capsule never changes. Every number a trick uses is a constant here.

signal landed(support: Object, impact: float)
signal jumped(in_air: bool)

const RUN_SPEED := 4.2
const RUN_ACCEL := 40.0
const AIR_ACCEL := 22.0
const JUMP_SPEED := 7.2
const GRAVITY := 22.0
## The plush is drawn this much larger than its collision capsule, so it reads on a phone.
const PLUSH_SCALE := 1.1
## How the plush stands: turned this far towards the camera as it faces its way.
const FACE_TOWARDS_CAMERA := 0.7

## Trick 1, stretch along the velocity: the faster it moves, the longer it gets.
const STRETCH_PER_SPEED := 0.045
const STRETCH_MAX := 0.35
## Running sideways counts for this share of a vertical speed.
const STRETCH_SIDEWAYS_SHARE := 0.35

## Trick 2, squash on landing, then a spring pulls the model back to rest.
const SQUASH_PER_SPEED := 0.055
const SQUASH_MAX := 0.46
const SQUASH_SECONDS := 0.07
const SPRING_SECONDS := 0.75
## A landing at least this fast makes the plush wobble.
const WOBBLE_SPEED := 5.5

## Trick 3, the ground answers: dust under the feet and a dip of the camera (see bedroom.gd).
const DUST_PER_SPEED := 0.12

## Trick 4, a second jump is weaker, and every fall is pulled down harder.
const AIR_JUMP_SPEED := 4.6
const AIR_JUMPS := 1
const FALL_GRAVITY_MULTIPLIER := 1.7

## The collision capsule. The plush's Visual is never allowed to change it.
const CAPSULE_RADIUS := 0.36
const CAPSULE_HEIGHT := 1.25

const PLUSH_SCENE := preload("res://plush.tscn")
const COLLISION_VIEW := preload("res://collision_view.gdshader")

## Which tricks are on: the tutorial switches them on one at a time.
class Layers extends RefCounted:
	var stretch := true
	var squash := true
	var ground := true
	var air_jump := true

	static func for_stage(stage: int) -> Layers:
		var layers := Layers.new()
		layers.stretch = stage >= 1
		layers.squash = stage >= 2
		layers.ground = stage >= 3
		layers.air_jump = stage >= 4
		return layers

var layers := Layers.new()
var visual := Node3D.new()
var plush: Plush
var collision_view := MeshInstance3D.new()
var squash := 0.0
var squash_tween: Tween
var support: Object
var jumps := 0
var air_jumps_left := AIR_JUMPS
var yaw := atan2(1.0, FACE_TOWARDS_CAMERA)
## The surface the plush stands on can give a little (a drum skin, a duck's back).
var sink := 0.0


func _ready() -> void:
	axis_lock_linear_z = true
	collision_layer = 0
	collision_mask = 1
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
	_build_collision_view()
	_build_blob_shadow()


## Back to a standing start at a point, with nothing remembered.
func respawn(at: Vector3) -> void:
	position = at
	velocity = Vector3.ZERO
	jumps = 0
	air_jumps_left = AIR_JUMPS
	squash = 0.0
	sink = 0.0
	support = null
	if squash_tween != null:
		squash_tween.kill()
	visual.transform = Transform3D.IDENTITY
	plush.set_pose(PlushMotion.Pose.LIVE)
	plush.motion.wobble = 0.0
	yaw = atan2(1.0, FACE_TOWARDS_CAMERA)
	plush.rotation.y = yaw


## One physics tick: read the input frame, apply the tricks that are on, and move.
func physics_step(input: InputFrame, delta: float) -> void:
	var was_on_floor := is_on_floor()
	if was_on_floor:
		air_jumps_left = AIR_JUMPS
	if input.jump_pressed:
		if was_on_floor:
			velocity.y = JUMP_SPEED
			jumps += 1
			jumped.emit(false)
		elif layers.air_jump and air_jumps_left > 0:
			air_jumps_left -= 1
			velocity.y = AIR_JUMP_SPEED
			jumps += 1
			jumped.emit(true)
	var gravity := GRAVITY
	if layers.air_jump and velocity.y < 0.0:
		gravity *= FALL_GRAVITY_MULTIPLIER
	velocity.y -= gravity * delta
	var accel := RUN_ACCEL if was_on_floor else AIR_ACCEL
	velocity.x = move_toward(velocity.x, input.move * RUN_SPEED, accel * delta)
	velocity.z = 0.0
	# The speed we hit the ground at is gone once move_and_slide has stopped us, so take it first.
	var fall_speed := -velocity.y
	move_and_slide()
	if is_on_floor() and not was_on_floor:
		support = get_last_slide_collision().get_collider()
		_land(fall_speed)
	if absf(input.move) > 0.1:
		var target := atan2(signf(input.move), FACE_TOWARDS_CAMERA)
		yaw = lerp_angle(yaw, target, 0.25)
		plush.rotation.y = yaw
	plush.drive(is_on_floor(), velocity.x, velocity.y, jumps, delta)
	_shape_visual()


func _land(impact: float) -> void:
	if layers.squash:
		_squash_and_spring(impact)
		if impact > WOBBLE_SPEED:
			plush.wobble(clampf((impact - WOBBLE_SPEED) / 4.0 + 0.5, 0.0, 1.0))
	landed.emit(support, impact)


## Flatten the model by the impact, then let an elastic tween spring it back to rest.
func _squash_and_spring(impact: float) -> void:
	var amount := minf(impact * SQUASH_PER_SPEED, SQUASH_MAX)
	if squash_tween != null:
		squash_tween.kill()
	squash_tween = create_tween()
	squash_tween.tween_property(self, "squash", amount, SQUASH_SECONDS)
	var back := squash_tween.tween_property(self, "squash", 0.0, SPRING_SECONDS)
	back.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Scale the Visual, never the body: stretch along the velocity in the air, squash on the ground.
func _shape_visual() -> void:
	var along := Basis.IDENTITY
	if layers.stretch and not is_on_floor():
		var speed := Vector2(velocity.x * STRETCH_SIDEWAYS_SHARE, velocity.y)
		var length := 1.0 + minf(speed.length() * STRETCH_PER_SPEED, STRETCH_MAX)
		var across := 1.0 / sqrt(length)
		var axis := Vector3(speed.x, speed.y, 0.0).normalized()
		along = Basis(
			Vector3.RIGHT * across + axis * (length - across) * axis.x,
			Vector3.UP * across + axis * (length - across) * axis.y,
			Vector3.BACK * across)
	var flat := 1.0 - squash
	var wide := 1.0 / sqrt(maxf(flat, 0.2))
	visual.basis = along * Basis.from_scale(Vector3(wide, flat, wide))
	if not is_on_floor():
		sink = 0.0 # Nothing under the plush gives any more once it has left the surface.
	visual.position.y = -sink


## The plush's own ground contact moves with whatever it stands on.
func set_sink(depth: float) -> void:
	sink = depth


## Show or hide the collision capsule: a clean wireframe, drawn over the plush.
func show_collision(on: bool) -> void:
	collision_view.visible = on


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
	blob.modulate = Color(0.0, 0.0, 0.02, 0.7)
	add_child(blob)


func _build_collision_view() -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = CAPSULE_RADIUS
	mesh.height = CAPSULE_HEIGHT
	mesh.radial_segments = 48
	mesh.rings = 24
	var material := ShaderMaterial.new()
	material.shader = COLLISION_VIEW
	mesh.material = material
	collision_view.mesh = mesh
	collision_view.position.y = CAPSULE_HEIGHT * 0.5
	collision_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	collision_view.visible = false
	add_child(collision_view)
