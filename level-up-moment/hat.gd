class_name Hat
extends RefCounted
## A straw sun hat turned on a lathe: a soft round crown, a wide floppy brim that dips at the edge, and a green band with a
## small bow. It sits on top of the plush's head, tipped back a little so the brim never covers the eyes.

const STRAW := Color(0.93, 0.78, 0.42)
const BAND := Color(0.2, 0.52, 0.28)
const WOOD_SHADER := preload("res://wood.gdshader")
## Where it sits in the plush's own space (metres) and how far it is tipped back, in degrees.
const POSITION := Vector3(0.0, 0.99, -0.05)
const TIP_BACK_DEGREES := 16.0
const SCALE := 1.0
## The crown is squashed a little so the hat sits low on the head, and the brim is narrower than the lathe's.
const CROWN_SQUASH := 0.77
const BRIM_SCALE := 0.74


static func build() -> Node3D:
	var root := Node3D.new()
	root.name = "SunHat"
	root.position = POSITION
	root.rotation_degrees.x = -TIP_BACK_DEGREES
	root.scale = Vector3.ONE * SCALE
	var straw := _straw(STRAW)
	var crown := MeshInstance3D.new()
	crown.mesh = Lathe.mesh(PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.4, 0.0), Vector2(0.42, 0.1), Vector2(0.4, 0.22), Vector2(0.34, 0.31),
		Vector2(0.24, 0.36), Vector2(0.12, 0.385), Vector2(0.0, 0.39)]), 48, true)
	crown.material_override = straw
	crown.scale = Vector3(1.0, CROWN_SQUASH, 1.0)
	root.add_child(crown)
	var brim := MeshInstance3D.new()
	brim.mesh = Lathe.mesh(PackedVector2Array([
		Vector2(0.0, -0.02), Vector2(0.42, -0.02), Vector2(0.62, -0.04), Vector2(0.8, -0.085), Vector2(0.86, -0.13),
		Vector2(0.86, -0.105), Vector2(0.8, -0.055), Vector2(0.62, -0.0), Vector2(0.4, 0.02), Vector2(0.0, 0.02)]), 56, true)
	brim.material_override = straw
	brim.scale = Vector3(BRIM_SCALE, 1.0, BRIM_SCALE)
	root.add_child(brim)
	var band := MeshInstance3D.new()
	band.mesh = Lathe.mesh(PackedVector2Array([
		Vector2(0.0, 0.03), Vector2(0.424, 0.03), Vector2(0.43, 0.13), Vector2(0.0, 0.13)]), 48, true)
	var ribbon := StandardMaterial3D.new()
	ribbon.albedo_color = BAND
	ribbon.roughness = 0.6
	ribbon.cull_mode = BaseMaterial3D.CULL_DISABLED
	band.material_override = ribbon
	band.scale = Vector3(1.0, CROWN_SQUASH, 1.0)
	root.add_child(band)
	for side in [-1.0, 1.0]:
		var loop := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.06
		s.height = 0.07
		loop.mesh = s
		loop.material_override = ribbon
		loop.position = Vector3(side * 0.06, 0.09 * CROWN_SQUASH, 0.43)
		loop.scale = Vector3(1.3, 0.8, 0.5)
		root.add_child(loop)
	return root


static func _straw(colour: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = WOOD_SHADER
	m.set_shader_parameter(&"tint", colour)
	m.set_shader_parameter(&"grain", 0.45)
	m.set_shader_parameter(&"plank", 0.03)
	m.set_shader_parameter(&"scale", 1.6)
	return m
