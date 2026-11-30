class_name Prop
extends Node3D
## A crate or a clay pot standing in the smash room. It holds two copies of itself built from the same parts:
## `whole`, which is what the player sees, and `precut`, the same prop already cut into pieces, each a
## RigidBody3D, hidden and frozen until the hit. The lesson (smash.gd) swaps one for the other.

const PIECE_FRICTION := 0.8
const PIECE_BOUNCE := 0.15
## The collision shapes are a little smaller than the parts, so no two pieces overlap at the start.
const SHAPE_INSET := 0.006
const POT_SHAPE_SHRINK := 0.96

var kind: Breakables.Kind
var whole := Node3D.new()
var precut := Node3D.new()
## The standing prop's own collider: debris that hits it bounces off. It is switched off when the prop breaks.
var collider := StaticBody3D.new()
var pieces: Array[RigidBody3D] = []
var whole_meshes: Array[MeshInstance3D] = []
var material: ShaderMaterial
var seed_value := 0.0


func _init(prop_kind: Breakables.Kind, seed_for_look: float) -> void:
	kind = prop_kind
	seed_value = seed_for_look
	name = "Crate" if kind == Breakables.Kind.CRATE else "Pot"
	whole.name = "Whole"
	precut.name = "Precut"
	add_child(whole)
	add_child(precut)
	add_child(collider)
	precut.visible = false
	if kind == Breakables.Kind.CRATE:
		material = Breakables.wood_material()
		_build_crate()
	else:
		material = Breakables.clay_material()
		_build_pot()


func _build_crate() -> void:
	var parts := Breakables.crate_parts()
	for i in parts.size():
		var part := parts[i]
		var size: Vector3 = part["size"]
		var mesh := BoxMesh.new()
		mesh.size = size
		var look := _look(size * 0.5, part["along"], seed_value + float(i) * 0.37)
		whole_meshes.append(_instance(whole, mesh, part["at"], look))
		var piece := _piece(parts[i]["volume"], part["at"])
		piece.name = "Crate%02d" % i
		var visual := _instance(piece, mesh, Vector3.ZERO, look)
		visual.name = "Visual"
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size - Vector3.ONE * SHAPE_INSET
		shape.shape = box
		piece.add_child(shape)
	# The dark inside, which is part of the whole crate only: when it is hidden the crate is hollow.
	var core := MeshInstance3D.new()
	var core_mesh := BoxMesh.new()
	core_mesh.size = Vector3.ONE * (Breakables.CRATE_EDGE - 0.07)
	var core_material := StandardMaterial3D.new()
	core_material.albedo_color = Color(0.09, 0.06, 0.045)
	core_material.roughness = 1.0
	core.mesh = core_mesh
	core.material_override = core_material
	core.position = Vector3(0.0, Breakables.CRATE_EDGE * 0.5, 0.0)
	whole.add_child(core)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3.ONE * Breakables.CRATE_EDGE
	shape.shape = box
	shape.position = Vector3(0.0, Breakables.CRATE_EDGE * 0.5, 0.0)
	collider.add_child(shape)


func _build_pot() -> void:
	var shards := Breakables.pot_parts()
	for i in shards.size():
		var shard := shards[i]
		var mesh: ArrayMesh = shard["mesh"]
		var look := {"seed": seed_value}
		whole_meshes.append(_instance(whole, mesh, Vector3.ZERO, look))
		var centre: Vector3 = shard["at"]
		var piece := _piece(shard["volume"], centre)
		piece.name = "Shard%02d" % i
		var visual := _instance(piece, mesh, -centre, look)
		visual.name = "Visual"
		var points := PackedVector3Array()
		for p: Vector3 in shard["points"]:
			points.append((p - centre) * POT_SHAPE_SHRINK)
		var hull := ConvexPolygonShape3D.new()
		hull.points = points
		var shape := CollisionShape3D.new()
		shape.shape = hull
		piece.add_child(shape)
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 0.2
	cylinder.height = 0.5
	shape.shape = cylinder
	shape.position = Vector3(0.0, 0.25, 0.0)
	collider.add_child(shape)


## The per-part look: its size, its grain axis and a seed, which the wood shader reads as instance uniforms.
func _look(half: Vector3, along: Vector3, seed_for_part: float) -> Dictionary:
	return {"half_size": half, "along": along, "seed": seed_for_part}


func _instance(parent: Node3D, mesh: Mesh, at: Vector3, look: Dictionary) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	for key: String in look:
		instance.set_instance_shader_parameter(key, look[key])
	parent.add_child(instance)
	return instance


## One piece: a frozen RigidBody3D with no collision until the swap, so it stays where the prop has it.
func _piece(volume: float, at: Vector3) -> RigidBody3D:
	var piece := RigidBody3D.new()
	piece.position = at
	piece.mass = maxf(volume * 3000.0, 0.05)
	var surface := PhysicsMaterial.new()
	surface.friction = PIECE_FRICTION
	surface.bounce = PIECE_BOUNCE
	piece.physics_material_override = surface
	piece.linear_damp = 0.1
	piece.angular_damp = 0.5
	piece.continuous_cd = true
	piece.freeze = true
	piece.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	piece.collision_layer = 0
	piece.collision_mask = 0
	precut.add_child(piece)
	pieces.append(piece)
	return piece


## Turn the whole prop bright, 0 to 1.
func set_flash(amount: float) -> void:
	for instance in whole_meshes:
		instance.set_instance_shader_parameter(&"flash", amount)


## A prop that only stands on a shelf: nothing of it will break, so it keeps just its whole.
func decorate() -> void:
	pieces.clear()
	precut.free()
	collider.free()
