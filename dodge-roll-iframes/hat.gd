class_name Hat
extends RefCounted
## An explorer's hat, turned on a lathe: a soft felt crown with a pinch, a wide brim, a leather band
## and a small red feather. It sits on the plush's head, tipped back so its face shows.

const FELT := Color(0.78, 0.6, 0.33)
const BAND := Color(0.32, 0.17, 0.1)
const FEATHER := Color(0.9, 0.22, 0.18)
## Where it sits on the head bone (metres, degrees back).
const POSITION := Vector3(0.0, 0.47, -0.2)
const TIP_BACK_DEGREES := 24.0
const SCALE := 0.68


static func build() -> Node3D:
	var root := Node3D.new()
	root.name = "Hat"
	root.position = POSITION
	root.rotation_degrees.x = -TIP_BACK_DEGREES
	root.scale = Vector3.ONE * SCALE
	var felt := _material(FELT, 0.95)
	var crown := MeshInstance3D.new()
	crown.mesh = Lathe.mesh(PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.34, 0.0), Vector2(0.34, 0.1), Vector2(0.33, 0.2), Vector2(0.29, 0.28),
		Vector2(0.22, 0.33), Vector2(0.12, 0.345), Vector2(0.0, 0.34)]), 40, true)
	crown.material_override = felt
	root.add_child(crown)
	var brim := MeshInstance3D.new()
	brim.mesh = Lathe.mesh(PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.45, 0.0), Vector2(0.66, 0.015), Vector2(0.74, 0.07), Vector2(0.74, 0.09),
		Vector2(0.64, 0.05), Vector2(0.4, 0.04), Vector2(0.0, 0.04)]), 48, true)
	brim.material_override = felt
	root.add_child(brim)
	var band := MeshInstance3D.new()
	band.mesh = Lathe.mesh(PackedVector2Array([
		Vector2(0.0, 0.04), Vector2(0.347, 0.04), Vector2(0.347, 0.125), Vector2(0.0, 0.125)]), 40, true)
	band.material_override = _material(BAND, 0.7)
	root.add_child(band)
	var feather := MeshInstance3D.new()
	var quill := PrismMesh.new()
	quill.size = Vector3(0.1, 0.34, 0.025)
	feather.mesh = quill
	feather.material_override = _material(FEATHER, 0.6)
	feather.position = Vector3(0.18, 0.2, 0.3)
	feather.rotation_degrees = Vector3(12.0, 0.0, -22.0)
	root.add_child(feather)
	return root


static func _material(colour: Color, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = roughness
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
