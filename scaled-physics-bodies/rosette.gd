class_name Rosette
extends RefCounted
## A prize rosette: a pleated disc of ribbon with a button in the middle and two tails. It faces +z, and its origin is the centre of the disc.

const PLEATS := 26


static func build(colour: Color, radius: float) -> Node3D:
	var node := Node3D.new()
	var ribbon := StandardMaterial3D.new()
	ribbon.albedo_color = colour
	ribbon.roughness = 0.5
	ribbon.cull_mode = BaseMaterial3D.CULL_DISABLED
	var tails := MeshInstance3D.new()
	tails.mesh = _tails(radius)
	tails.material_override = ribbon
	tails.position = Vector3(0.0, 0.0, -0.004)
	node.add_child(tails)
	var disc := MeshInstance3D.new()
	disc.mesh = _pleats(radius)
	disc.material_override = ribbon
	node.add_child(disc)
	var button := MeshInstance3D.new()
	var button_mesh := CylinderMesh.new()
	button_mesh.top_radius = radius * 0.42
	button_mesh.bottom_radius = radius * 0.46
	button_mesh.height = radius * 0.14
	button_mesh.radial_segments = 24
	button.mesh = button_mesh
	button.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	button.position = Vector3(0.0, 0.0, radius * 0.13)
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("#f7e7b0")
	gold.roughness = 0.4
	button.material_override = gold
	node.add_child(button)
	var ring := MeshInstance3D.new()
	var ring_mesh := CylinderMesh.new()
	ring_mesh.top_radius = radius * 0.3
	ring_mesh.bottom_radius = radius * 0.3
	ring_mesh.height = radius * 0.2
	ring_mesh.radial_segments = 24
	ring.mesh = ring_mesh
	ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	ring.position = Vector3(0.0, 0.0, radius * 0.17)
	var inner := StandardMaterial3D.new()
	inner.albedo_color = colour.darkened(0.15)
	inner.roughness = 0.5
	ring.material_override = inner
	node.add_child(ring)
	return node


## The ribbon rolled into pleats: a fan of triangles whose rim goes in and out and up and down.
static func _pleats(radius: float) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	vertices.append(Vector3(0.0, 0.0, radius * 0.1))
	normals.append(Vector3(0.0, 0.0, 1.0))
	var steps := PLEATS * 2
	for i in steps:
		var a := TAU * float(i) / steps
		var outer := i % 2 == 0
		var r := radius * (1.0 if outer else 0.86)
		vertices.append(Vector3(cos(a) * r, sin(a) * r, radius * (0.02 if outer else 0.07)))
		normals.append(Vector3(cos(a) * 0.3, sin(a) * 0.3, 1.0).normalized())
	var indices := PackedInt32Array()
	for i in steps:
		indices.append_array([0, 1 + (i + 1) % steps, 1 + i])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Two ribbon tails hanging below the disc, each with a V cut in its end.
static func _tails(radius: float) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for side: float in [-1.0, 1.0]:
		var top := Vector3(side * radius * 0.2, -radius * 0.3, 0.0)
		var wide := radius * 0.34
		var tilt := side * 0.28
		var tip := top + Vector3(tilt * radius * 2.0, -radius * 1.9, 0.0)
		var base := vertices.size()
		vertices.append_array([top + Vector3(-wide * 0.5, 0.0, 0.0), top + Vector3(wide * 0.5, 0.0, 0.0), tip + Vector3(wide * 0.5, 0.0, 0.0), tip + Vector3(0.0, radius * 0.3, 0.0), tip + Vector3(-wide * 0.5, 0.0, 0.0)])
		for i in 5:
			normals.append(Vector3(0.0, 0.0, 1.0))
		indices.append_array([base, base + 4, base + 3, base, base + 3, base + 2, base, base + 2, base + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
