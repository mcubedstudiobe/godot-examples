class_name Pumpkin
extends RigidBody3D
## A giant pumpkin, and this demo's lesson. A physics body wants to stay at scale one: Jolt cannot scale some shapes unevenly (a sphere, a capsule, a
## cylinder), so it forces an uneven scale to an even one, the average of the three axes, and logs "A scale of ... is not supported by Jolt Physics for
## this shape/body". The collider then stops fitting the mesh. The stages are the plain mistake and the three steps that fix it:
##
##   stage 0  the mistake: the body itself is squashed with the scale tool, and its shape is a sphere
##   stage 1  leave the RigidBody3D at scale one
##   stage 2  put the mesh inside it and scale that (the MeshInstance3D child carries PUMPKIN_SCALE)
##   stage 3  size the collision shape with its own numbers (a ConvexPolygonShape3D built from the scaled points, or a BoxShape3D.size)
##   stage 4  as stage 3, and a slice that breaks off a scaled model gets a clean rotation, with the scale on its own mesh
##
## The stages are cumulative from 1 to 3. Only stage 0 puts a scale on the body.

enum Fit { CONVEX, BOX }

## The radius of the pumpkin before it is squashed.
const PUMPKIN_RADIUS := 0.5
## The squash: made with the scale tool on a stage 0 pumpkin, put on the mesh inside it from stage 2.
const PUMPKIN_SCALE := Vector3(1.5, 0.5, 1.5)
## How fast a slice leaves the pumpkin, in metres per second.
const SLICE_IMPULSE := 4.6
const SLICE_SPIN := 4.0
## How the squashed shape is sized from stage 3: a hull of the scaled points, or a box.
const FIT := Fit.CONVEX
const MASS := 40.0
const SLICE_MASS := 5.0
## Rolling drag: a ball keeps rolling, a heavy pumpkin on a weighing deck should come to rest.
const LINEAR_DAMP := 0.12
const ANGULAR_DAMP := 0.5
## A little weight low in the pumpkin, so one that has been knocked onto its edge rocks back and lies flat, as a heavy squash does.
const COM_DROP := -0.2
const GROUP := &"pumpkin"

signal sliced(slice: RigidBody3D)

var stage := 0
var fit := FIT
## The model inside the body: the gores and the stem. From stage 2 it carries PUMPKIN_SCALE.
var model := Node3D.new()
var gores: Array[MeshInstance3D] = []
var shape_node := CollisionShape3D.new()
var has_slice := true
## The shape's own numbers as they were set, for the log and the outline: the sphere's radius, or the hull.
var shape_radius := 0.0
var cut_done := false
var slice: RigidBody3D
## The loudest hit since the last tick, for the sound.
var hit_speed := 0.0
var last_velocity := Vector3.ZERO


static func make(at_stage: int, at_fit := FIT) -> Pumpkin:
	var pumpkin := Pumpkin.new()
	pumpkin.stage = at_stage
	pumpkin.fit = at_fit
	return pumpkin


func _ready() -> void:
	add_to_group(GROUP)
	collision_layer = 2
	collision_mask = 1 | 2
	mass = MASS
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, COM_DROP, 0.0)
	linear_damp = LINEAR_DAMP
	angular_damp = ANGULAR_DAMP
	var material := PhysicsMaterial.new()
	material.friction = 0.15
	material.bounce = 0.05
	physics_material_override = material
	contact_monitor = true
	max_contacts_reported = 6
	body_entered.connect(_on_body_entered)
	_build_model()
	_build_collider()


func _physics_process(_delta: float) -> void:
	hit_speed = maxf(0.0, last_velocity.length() - linear_velocity.length())
	last_velocity = linear_velocity


func _build_model() -> void:
	add_child(model)
	for k in PumpkinMesh.RIBS:
		var gore := MeshInstance3D.new()
		gore.mesh = PumpkinMesh.gore(k, PUMPKIN_RADIUS)
		gore.set_surface_override_material(0, PumpkinMesh.skin_material())
		gore.set_surface_override_material(1, PumpkinMesh.flesh_material())
		gore.set_meta(&"k", k)
		model.add_child(gore)
		gores.append(gore)
	var stem := MeshInstance3D.new()
	stem.mesh = PumpkinMesh.stem(PUMPKIN_RADIUS)
	stem.material_override = PumpkinMesh.stem_material()
	stem.position = Vector3(0.0, PUMPKIN_RADIUS * 0.8, 0.0)
	stem.rotation_degrees = Vector3(0.0, 0.0, -9.0)
	model.add_child(stem)
	# Stage 0 is the mistake: the whole body is squashed. From stage 2 the squash is on the mesh inside the body instead, and the body stays at scale one.
	if stage == 0:
		scale = PUMPKIN_SCALE
	elif stage >= 2:
		model.scale = PUMPKIN_SCALE


func _build_collider() -> void:
	if stage < 3:
		var sphere := SphereShape3D.new()
		sphere.radius = PUMPKIN_RADIUS
		shape_node.shape = sphere
		shape_radius = sphere.radius
	else:
		shape_node.shape = sized_shape(PumpkinMesh.hull_points(PUMPKIN_RADIUS))
	add_child(shape_node)


## The collision shape for the squashed pumpkin, sized directly from the model's own scale: a hull of its points once they are scaled, or a box of its size.
func sized_shape(unit_points: PackedVector3Array) -> Shape3D:
	var scaled := model.scale
	if fit == Fit.BOX:
		var box := BoxShape3D.new()
		var low := Vector3(INF, INF, INF)
		var high := Vector3(-INF, -INF, -INF)
		for p in unit_points:
			low = low.min(p * scaled)
			high = high.max(p * scaled)
		box.size = high - low
		shape_node.position = (high + low) * 0.5
		return box
	var points := PackedVector3Array()
	for p in unit_points:
		points.append(p * scaled)
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	return hull


## The lowest point of the pumpkin when it lies flat, below its centre. A new body is put this high above its floor so it starts at rest.
func rest_height() -> float:
	if stage == 0:
		return PUMPKIN_RADIUS * (scale.x + scale.y + scale.z) / 3.0
	if stage < 3:
		return PUMPKIN_RADIUS
	var low := 0.0
	for p in PumpkinMesh.hull_points(PUMPKIN_RADIUS):
		low = maxf(low, -p.y * model.scale.y)
	return low


func _on_body_entered(other: Node) -> void:
	if stage >= 4 and not cut_done and other.is_in_group(&"stop"):
		cut_done = true
		cut_slice.call_deferred(other)


## A slice breaks off. It is one gore of the scaled model, and the model's scale is what the new body must not inherit: its transform is the gore's
## position with a clean rotation (orthonormalized() throws the scale away), the gore's scale goes on its mesh, and its collision shape is sized
## from the gore's points once they are scaled.
func cut_slice(from: Node) -> void:
	var part := _gore_facing(((from as Node3D).global_position - global_position).normalized())
	var body := RigidBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 1 | 2
	body.mass = SLICE_MASS
	body.linear_damp = 0.15
	body.angular_damp = 0.3
	var material := PhysicsMaterial.new()
	material.friction = 0.8
	material.bounce = 0.1
	body.physics_material_override = material
	body.transform = Transform3D(part.global_basis.orthonormalized(), part.global_position)
	var mesh := MeshInstance3D.new()
	mesh.mesh = part.mesh
	mesh.set_surface_override_material(0, PumpkinMesh.skin_material())
	mesh.set_surface_override_material(1, PumpkinMesh.flesh_material())
	mesh.scale = part.global_basis.get_scale()
	body.add_child(mesh)
	var points := PackedVector3Array()
	var first := _gore_index(part)
	for p in PumpkinMesh.hull_points(PUMPKIN_RADIUS, first, 1):
		points.append(p * mesh.scale)
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	var collider := CollisionShape3D.new()
	collider.shape = hull
	body.add_child(collider)
	body.add_to_group(GROUP)
	get_parent().add_child(body)
	# Up, and back over the pumpkin's shoulder towards the viewer, so the slice arcs high in the picture and lands on the deck in plain view.
	body.linear_velocity = linear_velocity + Vector3(-0.2, 1.0, 0.14).normalized() * SLICE_IMPULSE
	body.angular_velocity = Vector3(SLICE_SPIN * 0.4, SLICE_SPIN * 0.2, -SLICE_SPIN)
	slice = body
	gores.erase(part)
	part.queue_free()
	_refit_after_cut()
	sliced.emit(body)


## The gore whose middle faces `direction` (a world direction) most.
func _gore_facing(direction: Vector3) -> MeshInstance3D:
	var best: MeshInstance3D = gores[0]
	var best_dot := -2.0
	for g in gores:
		var k := _gore_index(g)
		var out := (global_basis.orthonormalized() * PumpkinMesh.gore_direction(k)).normalized()
		if out.dot(direction) > best_dot:
			best_dot = out.dot(direction)
			best = g
	return best


func _gore_index(gore: MeshInstance3D) -> int:
	return int(gore.get_meta(&"k"))


## The pumpkin without its slice no longer fills the shape it had: size the hull again from the gores that are left.
func _refit_after_cut() -> void:
	var points := PackedVector3Array()
	for g in gores:
		points.append_array(PumpkinMesh.hull_points(PUMPKIN_RADIUS, _gore_index(g), 1))
	shape_node.set_deferred(&"shape", sized_shape(points))


## How far the pumpkin's rim is from its middle along the lane, as the picture shows it.
func rim_reach() -> float:
	return PUMPKIN_RADIUS * (scale.x if stage == 0 else model.scale.x)
