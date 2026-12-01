class_name Gear
extends RefCounted
## What the plush carries and wears, built from a lathe and a few primitives: the bat it holds in its
## right hand and the safety goggles on its head.

const WOOD := Color("#d9a35f")
const TAPE := Color("#23282f")
const RING := Color("#e34b3a")
const FRAME := Color("#ffb21f")


static func gloss(color: Color, roughness := 0.3, clearcoat := 0.6) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.clearcoat_enabled = true
	material.clearcoat = clearcoat
	material.clearcoat_roughness = 0.2
	return material


static func rubber(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.6
	material.rim_enabled = true
	material.rim = 0.25
	material.rim_tint = 0.4
	return material


static func _part(parent: Node3D, mesh: Mesh, material: Material, at: Vector3, turn := Vector3.ZERO) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	if mesh is ArrayMesh:
		mesh.surface_set_material(0, material)
	else:
		mesh.material = material
	part.mesh = mesh
	part.position = at
	part.rotation_degrees = turn
	parent.add_child(part)
	if parent.has_meta(&"no_shadow"):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part


static func _cylinder(radius: float, height: float, segments := 32) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 1
	return mesh


## The profile of the bat, knob to barrel end: (radius, distance along the bat).
const BAT_PROFILE := [
	[0.0, -0.12], [0.03, -0.116], [0.046, -0.1], [0.05, -0.082], [0.043, -0.06], [0.026, -0.036], [0.0165, -0.012],
	[0.0155, 0.0], [0.0155, 0.26], [0.02, 0.36], [0.032, 0.48], [0.046, 0.6], [0.055, 0.7], [0.058, 0.78],
	[0.056, 0.86], [0.05, 0.92], [0.042, 0.95], [0.03, 0.968], [0.016, 0.977], [0.0, 0.98],
]
## How far along the bat the sweet spot is, and where the hands hold it.
const BAT_SWEET_SPOT := 0.76
const BAT_GRIP := 0.12


## The bat. It is built in the hand bone's own frame: the bat runs along the bone's +X with the hands round
## the grip, and the Face marker sits on the sweet spot of the barrel.
static func make_bat() -> Node3D:
	var bat := Node3D.new()
	bat.name = "Bat"
	bat.position = Vector3(0.0, 0.1, 0.0)
	var profile := PackedVector2Array()
	for p in BAT_PROFILE:
		profile.append(Vector2(p[0], p[1]))
	var wood_material := gloss(WOOD, 0.35, 0.7)
	# The end caps are one-triangle-wide fans at the poles: draw both faces so none is culled.
	wood_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var wood := _part(bat, Lathe.revolve(profile, 40), wood_material, Vector3(-BAT_GRIP, 0.0, 0.0), Vector3(0.0, 0.0, -90.0))
	wood.name = "Wood"
	# Dark tape wraps the grip, and a red ring marks the barrel.
	var tape := _cylinder(0.0185, 0.25)
	_part(bat, tape, rubber(TAPE), Vector3(0.13, 0.0, 0.0), Vector3(0.0, 0.0, 90.0))
	var band := _cylinder(0.0575, 0.035)
	_part(bat, band, gloss(RING, 0.4, 0.4), Vector3(0.6 - BAT_GRIP + 0.0, 0.0, 0.0), Vector3(0.0, 0.0, 90.0))
	var face := Marker3D.new()
	face.name = "Face"
	face.position = Vector3(BAT_SWEET_SPOT - BAT_GRIP, 0.0, 0.0)
	bat.add_child(face)
	return bat


## Safety goggles: a bright rubber frame round two glossy lenses, a nose bridge and a strap round the head.
## They ride in the head bone's own frame: +Y up, +Z to the front.
static func make_goggles() -> Node3D:
	var goggles := Node3D.new()
	goggles.name = "Goggles"
	# Thin rings throw a jagged shadow ring onto whatever stands behind them; the goggles cast none.
	goggles.set_meta(&"no_shadow", true)
	goggles.position = Vector3(0.0, 0.227, 0.0)
	var frame := rubber(FRAME)
	var lens := StandardMaterial3D.new()
	lens.albedo_color = Color(0.7, 0.9, 1.0, 0.16)
	lens.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lens.roughness = 0.05
	lens.metallic_specular = 1.0
	lens.clearcoat_enabled = true
	lens.clearcoat = 1.0
	for side in [-1.0, 1.0]:
		var rim := TorusMesh.new()
		rim.inner_radius = 0.105
		rim.outer_radius = 0.145
		_part(goggles, rim, frame, Vector3(side * 0.207, 0.0, 0.425), Vector3(90.0, 0.0, 0.0))
		_part(goggles, _cylinder(0.118, 0.012, 40), lens, Vector3(side * 0.207, 0.0, 0.435), Vector3(90.0, 0.0, 0.0))
	_part(goggles, _cylinder(0.05, 0.16, 16), frame, Vector3(0.0, 0.0, 0.43), Vector3(0.0, 0.0, 90.0))
	# The strap runs round the head, a flat ring a little wider than the head.
	var strap := TorusMesh.new()
	strap.inner_radius = 0.455
	strap.outer_radius = 0.48
	var band := _part(goggles, strap, rubber(Color("#2b3340")), Vector3(0.0, 0.0, 0.0))
	band.scale = Vector3(1.0, 1.0, 0.74)
	return goggles
