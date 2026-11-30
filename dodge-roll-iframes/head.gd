class_name StoneHead
extends Node3D
## A carved stone head with an open mouth: a brow, glowing amber eyes, a big nose, round cheeks and a
## headdress of stacked blocks. It faces its own -Z. The mouth is a short stone tube, and the head
## spits a dart out of it. Some heads are only carved into the wall and never fire.

const STONE_SHADER := preload("res://stone.gdshader")

var muzzle_node := Node3D.new()
var eyes: Array[MeshInstance3D] = []
var kick := 0.0
var rest_position := Vector3.ZERO


## Where the dart leaves, in world space.
func muzzle() -> Vector3:
	return muzzle_node.global_position


func spit() -> void:
	kick = 1.0


func step(delta: float) -> void:
	kick = move_toward(kick, 0.0, delta * 4.0)
	position = rest_position + transform.basis.z * 0.07 * kick
	for eye in eyes:
		(eye.material_override as StandardMaterial3D).emission_energy_multiplier = 1.4 + 3.0 * kick


static func build(shooter: bool) -> StoneHead:
	var head := StoneHead.new()
	var stone := Scenery.stone_material(Color(0.62, 0.55, 0.4), Color(0.4, 0.38, 0.32), 0.45)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.04, 0.03, 0.03)
	dark.roughness = 1.0
	head._part(BoxMesh.new(), Vector3(0.74, 0.84, 0.7), Vector3(0.0, 0.0, 0.0), stone)
	head._part(BoxMesh.new(), Vector3(0.82, 0.14, 0.3), Vector3(0.0, 0.2, -0.3), stone)
	head._part(BoxMesh.new(), Vector3(0.46, 0.14, 0.4), Vector3(0.0, 0.55, 0.0), stone)
	head._part(BoxMesh.new(), Vector3(0.34, 0.14, 0.3), Vector3(0.0, 0.68, 0.0), stone)
	head._part(BoxMesh.new(), Vector3(0.2, 0.14, 0.2), Vector3(0.0, 0.81, 0.0), stone)
	head._part(BoxMesh.new(), Vector3(0.14, 0.3, 0.2), Vector3(0.44, 0.0, 0.0), stone)
	head._part(BoxMesh.new(), Vector3(0.14, 0.3, 0.2), Vector3(-0.44, 0.0, 0.0), stone)
	head._part(BoxMesh.new(), Vector3(0.44, 0.16, 0.3), Vector3(0.0, -0.44, -0.18), stone)
	var nose := PrismMesh.new()
	head._part(nose, Vector3(0.2, 0.34, 0.3), Vector3(0.0, -0.02, -0.4), stone, Vector3(0.0, 0.0, 0.0))
	for side in [-1.0, 1.0]:
		head._part(SphereMesh.new(), Vector3(0.3, 0.26, 0.26), Vector3(side * 0.28, -0.15, -0.28), stone)
		head._part(BoxMesh.new(), Vector3(0.24, 0.12, 0.1), Vector3(side * 0.2, 0.1, -0.35), dark)
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color(1.0, 0.62, 0.12)
		glow.emission_enabled = true
		glow.emission = Color(1.0, 0.55, 0.08)
		glow.emission_energy_multiplier = 1.4
		var eye := head._part(SphereMesh.new(), Vector3(0.12, 0.12, 0.12), Vector3(side * 0.2, 0.1, -0.33), glow)
		head.eyes.append(eye)
	head._part(CylinderMesh.new(), Vector3(0.28, 0.3, 0.28), Vector3(0.0, -0.27, -0.45), stone, Vector3(90.0, 0.0, 0.0))
	var inner := StandardMaterial3D.new()
	inner.albedo_color = Color(0.03, 0.02, 0.02)
	inner.emission_enabled = true
	inner.emission = Color(0.8, 0.3, 0.05)
	inner.emission_energy_multiplier = 0.45 if shooter else 0.0
	head._part(CylinderMesh.new(), Vector3(0.18, 0.04, 0.18), Vector3(0.0, -0.27, -0.605), inner, Vector3(90.0, 0.0, 0.0))
	head.muzzle_node.position = Vector3(0.0, -0.27, -0.64)
	head.add_child(head.muzzle_node)
	return head


func _part(mesh: Mesh, size: Vector3, at: Vector3, material: Material, rotate_degrees := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	if mesh is BoxMesh:
		(mesh as BoxMesh).size = size
	elif mesh is SphereMesh:
		(mesh as SphereMesh).radius = 0.5
		(mesh as SphereMesh).height = 1.0
		m.scale = size
	elif mesh is CylinderMesh:
		(mesh as CylinderMesh).top_radius = 0.5
		(mesh as CylinderMesh).bottom_radius = 0.5
		(mesh as CylinderMesh).height = 1.0
		m.scale = Vector3(size.x, size.y, size.z)
	elif mesh is PrismMesh:
		(mesh as PrismMesh).size = size
		(mesh as PrismMesh).left_to_right = 0.5
	m.mesh = mesh
	m.position = at
	m.rotation_degrees = rotate_degrees
	m.material_override = material
	add_child(m)
	return m
