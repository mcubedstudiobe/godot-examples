class_name Arrow
extends RigidBody3D
## A foam-tipped arrow: a RigidBody3D that flies along its own velocity, falls a little under a gentle gravity, and sticks where
## its tip first touches the target face, the hay or the lawn. Its origin is its tip and its shaft runs back along +z, so
## `Basis.looking_at(velocity)` points the tip where the arrow is going.

## The arrow has stopped in something: where its tip is (world), the target face's centre-relative offset is worked out by the range.
signal stuck(arrow: Arrow)

const LENGTH := 0.72
const SHAFT_RADIUS := 0.011
const TIP_LENGTH := 0.07
const TIP_RADIUS := 0.026
## How far the tip is pushed into what it hit when it sticks, so it looks embedded and not resting on the surface.
const EMBED := 0.07
## A gentle gravity, so a slow arrow drops further than a fast one without tumbling out of the sky.
const GRAVITY_SCALE := 1.0

var flying := false
var landed_at := Vector3.ZERO
var launch_speed := 0.0
var shot := -1
var hit_name := ""
## The direction the arrow was flying in as the last physics step began: the contact has already stopped it by the time the range hears of it.
var fly_direction := Vector3.FORWARD
var fade_tween: Tween


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	gravity_scale = GRAVITY_SCALE
	mass = 0.05
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	can_sleep = false
	freeze = true
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	visible = false
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.03
	shape.shape = ball
	add_child(shape)
	add_child(make_visual())
	body_entered.connect(_on_body_entered)


## The visual: a pale wooden shaft, an orange foam tip at the origin, and three red-and-white vanes near the tail.
static func make_visual() -> Node3D:
	var root := Node3D.new()
	root.name = "Visual"
	var shaft_material := StandardMaterial3D.new()
	shaft_material.albedo_color = Color("#f1e2b6")
	shaft_material.roughness = 0.6
	var foam_material := StandardMaterial3D.new()
	foam_material.albedo_color = Color("#ff8a2a")
	foam_material.roughness = 0.8
	foam_material.emission_enabled = true
	foam_material.emission = Color("#ff7a1a")
	foam_material.emission_energy_multiplier = 0.25
	var vane_red := StandardMaterial3D.new()
	vane_red.albedo_color = Color("#e63b2e")
	vane_red.roughness = 0.7
	vane_red.cull_mode = BaseMaterial3D.CULL_DISABLED
	var vane_white := StandardMaterial3D.new()
	vane_white.albedo_color = Color("#fff6e4")
	vane_white.roughness = 0.7
	vane_white.cull_mode = BaseMaterial3D.CULL_DISABLED
	var shaft := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = SHAFT_RADIUS
	cylinder.bottom_radius = SHAFT_RADIUS
	cylinder.height = LENGTH
	cylinder.radial_segments = 8
	cylinder.rings = 1
	shaft.mesh = cylinder
	shaft.material_override = shaft_material
	shaft.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	shaft.position = Vector3(0.0, 0.0, LENGTH * 0.5)
	root.add_child(shaft)
	var tip := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = TIP_RADIUS
	ball.height = TIP_RADIUS * 2.0
	ball.radial_segments = 16
	ball.rings = 8
	tip.mesh = ball
	tip.material_override = foam_material
	tip.scale = Vector3(1.0, 1.0, 1.7)
	tip.position = Vector3(0.0, 0.0, TIP_LENGTH * 0.5)
	root.add_child(tip)
	for i in 3:
		var vane := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(0.15, 0.055)
		vane.mesh = quad
		vane.material_override = vane_red if i == 0 else vane_white
		# The quad lies along the shaft (z) and stands out from it; three of them 120 degrees apart.
		vane.rotation_degrees = Vector3(0.0, 90.0, 0.0)
		var holder := Node3D.new()
		holder.rotation_degrees = Vector3(0.0, 0.0, 120.0 * float(i))
		holder.add_child(vane)
		vane.position = Vector3(0.0, 0.026, LENGTH - 0.1)
		root.add_child(holder)
	return root


## Put the arrow on the bow's string, not flying: it is shown, frozen, and the caller places it.
func reset_to(at: Transform3D) -> void:
	if fade_tween != null:
		fade_tween.kill()
	flying = false
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	scale = Vector3.ONE
	global_transform = at
	visible = false


## Let go: the arrow leaves its tip's place at this speed, along this direction.
func launch(at: Vector3, direction: Vector3, speed: float, number: int) -> void:
	reset_to(Transform3D(Basis.looking_at(direction, Vector3.UP), at))
	visible = true
	shot = number
	launch_speed = speed
	hit_name = ""
	flying = true
	freeze = false
	linear_velocity = direction.normalized() * speed


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if not flying:
		return
	var velocity := state.linear_velocity
	if velocity.length() > 0.5:
		fly_direction = velocity.normalized()
		# The shaft follows the flight, a tip-first arrow all the way down.
		state.transform = Transform3D(Basis.looking_at(velocity.normalized(), Vector3.UP), state.transform.origin)
	state.angular_velocity = Vector3.ZERO


func _on_body_entered(body: Node) -> void:
	if not flying:
		return
	flying = false
	hit_name = String(body.name)
	var direction := fly_direction
	# Stop where the tip touched, then push it a little way in along its own line, and freeze it there.
	set_deferred(&"freeze", true)
	set_deferred(&"linear_velocity", Vector3.ZERO)
	set_deferred(&"global_position", global_position + direction * EMBED)
	landed_at = global_position + direction * EMBED
	stuck.emit(self)


## Shrink a stuck arrow away, so the next shot's slot is free and the target is never a pin cushion.
func retire(seconds: float) -> void:
	if fade_tween != null:
		fade_tween.kill()
	fade_tween = create_tween()
	fade_tween.tween_property(self, "scale", Vector3.ONE * 0.01, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	fade_tween.tween_callback(func() -> void: visible = false)
