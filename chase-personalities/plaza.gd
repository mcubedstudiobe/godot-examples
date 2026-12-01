class_name Plaza
extends Node3D
## The market square's solid parts: the ground, the walls round it and everything a plush has to run round, as static colliders,
## and the navigation mesh baked from them. The look of it (cobbles, awnings, flowers) is scenery.gd's job; the places are here,
## so the paths and the pictures cannot drift apart.

## Half the walkable square, in metres (x, z). +x is right, +z is toward the camera.
const HALF := Vector2(10.0, 7.0)
## Stalls and crates are boxes: centre x, centre z, width, depth.
const STALLS: Array[Vector4] = [
	Vector4(-5.5, -1.0, 4.0, 2.0),
	Vector4(-1.5, -1.0, 4.0, 2.0),
	Vector4(-8.0, -5.6, 3.6, 1.8),
	Vector4(-8.0, 5.6, 3.0, 1.8),
	Vector4(8.2, 5.6, 3.0, 1.8),
]
const CRATES: Array[Vector4] = [
	Vector4(3.0, 5.8, 1.4, 1.4),
	Vector4(4.4, 6.1, 1.0, 1.0),
	Vector4(-1.6, -5.9, 1.4, 1.4),
	Vector4(9.0, 1.8, 1.2, 1.2),
]
## The fountain and the barrels are cylinders: centre x, centre z, radius.
const FOUNTAIN := Vector3(6.0, -3.6, 1.6)
const BARRELS: Array[Vector3] = [
	Vector3(-9.2, 1.4, 0.55),
	Vector3(-8.5, 2.3, 0.55),
	Vector3(3.8, -6.0, 0.55),
	Vector3(9.3, -1.2, 0.55),
]
const STALL_HEIGHT := 1.3
const CRATE_HEIGHT := 1.2
const BARREL_HEIGHT := 1.1
const FOUNTAIN_HEIGHT := 1.0
## The agent the navigation mesh is baked for: a little wider than a baker, so a path keeps clear of every stall.
const AGENT_RADIUS := 0.55
const LAYER_WORLD := 1
## How far above the floor the baked mesh lies (about twice the bake's cell height).
const MESH_FLOAT := 0.5

var region := NavigationRegion3D.new()


func build() -> void:
	_ground()
	_walls()
	for s in STALLS:
		_box(Vector3(s.x, STALL_HEIGHT * 0.5, s.y), Vector3(s.z, STALL_HEIGHT, s.w))
	for c in CRATES:
		_box(Vector3(c.x, CRATE_HEIGHT * 0.5, c.y), Vector3(c.z, CRATE_HEIGHT, c.w))
	_cylinder(Vector3(FOUNTAIN.x, FOUNTAIN_HEIGHT * 0.5, FOUNTAIN.y), FOUNTAIN.z, FOUNTAIN_HEIGHT)
	for b in BARRELS:
		_cylinder(Vector3(b.x, BARREL_HEIGHT * 0.5, b.y), b.z, BARREL_HEIGHT)
	_bake()


func _ground() -> void:
	_box(Vector3(0.0, -0.5, 0.0), Vector3(HALF.x * 2.0 + 6.0, 1.0, HALF.y * 2.0 + 6.0))


## Four walls just outside the square, tall enough that nobody runs off it.
func _walls() -> void:
	var tall := 4.0
	_box(Vector3(0.0, tall * 0.5, -HALF.y - 0.5), Vector3(HALF.x * 2.0 + 4.0, tall, 1.0))
	_box(Vector3(0.0, tall * 0.5, HALF.y + 0.5), Vector3(HALF.x * 2.0 + 4.0, tall, 1.0))
	_box(Vector3(-HALF.x - 0.5, tall * 0.5, 0.0), Vector3(1.0, tall, HALF.y * 2.0))
	_box(Vector3(HALF.x + 0.5, tall * 0.5, 0.0), Vector3(1.0, tall, HALF.y * 2.0))


func _box(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	add_child(body)


func _cylinder(at: Vector3, radius: float, height: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_WORLD
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = radius
	cylinder.height = height
	shape.shape = cylinder
	body.add_child(shape)
	body.position = at
	add_child(body)


## Bake the walkable mesh from the colliders above, once and on this thread, so every run of the demo gets the same mesh.
func _bake() -> void:
	var mesh := NavigationMesh.new()
	mesh.agent_radius = AGENT_RADIUS
	mesh.agent_height = 1.8
	mesh.cell_size = 0.25
	mesh.cell_height = 0.25
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = LAYER_WORLD
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, self)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	region.navigation_mesh = mesh
	add_child(region)
