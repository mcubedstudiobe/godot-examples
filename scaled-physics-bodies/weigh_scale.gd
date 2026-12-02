class_name WeighScale
extends Node3D
## The show's weighing scale: a plate in the deck, a cast-iron column and a big dial. The needle swings to the weight of whatever lies on the plate
## and settles with a little overshoot. It adds up the mass of every body its Area3D overlaps, so it is the physics that reads the weight,
## not the script that knows the pumpkin.

## The dial's travel in radians, clockwise from the lower left (dial.gdshader draws the same sweep), and the weight at the end of it.
const SWEEP := 4.7
const FULL_WEIGHT := 60.0
const SPRING := 120.0
const DAMPING := 6.5
const NEEDLE_COLOUR := Color("#d71f1f")

var area: Area3D
var needle_pivot := Node3D.new()
var fraction := 0.0
var velocity := 0.0
var weight := 0.0
var rung := false


func build(iron: Material, brass: Material, dial_shader: Shader) -> void:
	var column := MeshInstance3D.new()
	var column_mesh := CylinderMesh.new()
	column_mesh.top_radius = 0.1
	column_mesh.bottom_radius = 0.16
	column_mesh.height = 1.7
	column_mesh.radial_segments = 16
	column.mesh = column_mesh
	column.material_override = iron
	column.position = Vector3(0.0, 0.85, 0.0)
	add_child(column)
	var base := MeshInstance3D.new()
	var base_mesh := BoxMesh.new()
	base_mesh.size = Vector3(0.6, 0.12, 0.5)
	base.mesh = base_mesh
	base.material_override = iron
	base.position = Vector3(0.0, 0.06, 0.0)
	add_child(base)
	var housing := MeshInstance3D.new()
	var housing_mesh := CylinderMesh.new()
	housing_mesh.top_radius = 0.6
	housing_mesh.bottom_radius = 0.6
	housing_mesh.height = 0.2
	housing_mesh.radial_segments = 36
	housing.mesh = housing_mesh
	housing.material_override = brass
	housing.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	housing.position = Vector3(0.0, 2.05, 0.0)
	add_child(housing)
	var face := MeshInstance3D.new()
	var face_mesh := QuadMesh.new()
	face_mesh.size = Vector2(1.08, 1.08)
	face.mesh = face_mesh
	var face_material := ShaderMaterial.new()
	face_material.shader = dial_shader
	face_material.set_shader_parameter(&"sweep", SWEEP)
	face.material_override = face_material
	face.position = Vector3(0.0, 2.05, 0.105)
	add_child(face)
	needle_pivot.position = Vector3(0.0, 2.05, 0.12)
	add_child(needle_pivot)
	var needle := MeshInstance3D.new()
	var needle_mesh := BoxMesh.new()
	needle_mesh.size = Vector3(0.035, 0.46, 0.012)
	needle.mesh = needle_mesh
	var red := StandardMaterial3D.new()
	red.albedo_color = NEEDLE_COLOUR
	red.roughness = 0.4
	needle.material_override = red
	needle.position = Vector3(0.0, -0.18, 0.0)
	needle_pivot.add_child(needle)
	var hub := MeshInstance3D.new()
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = 0.055
	hub_mesh.bottom_radius = 0.055
	hub_mesh.height = 0.03
	hub.mesh = hub_mesh
	hub.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	hub.material_override = brass
	needle_pivot.add_child(hub)
	_point()


func reset() -> void:
	fraction = 0.0
	velocity = 0.0
	weight = 0.0
	_point()


func _physics_process(delta: float) -> void:
	weight = 0.0
	if area != null:
		for body in area.get_overlapping_bodies():
			var rigid := body as RigidBody3D
			if rigid != null and rigid.linear_velocity.length() < 1.2:
				weight += rigid.mass
	var goal := clampf(weight / FULL_WEIGHT, 0.0, 1.0)
	velocity += ((goal - fraction) * SPRING - velocity * DAMPING) * delta
	fraction = clampf(fraction + velocity * delta, 0.0, 1.05)
	_point()


## The needle rests at the dial's lower left and sweeps clockwise to its lower right.
func _point() -> void:
	needle_pivot.rotation.z = PI - (SWEEP * (fraction - 0.5))
