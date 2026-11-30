extends RefCounted
## The things the plushes carry and wear, built from primitives with a few good materials: the
## hero's big rubber mallet and hard hat, and the stitched patches and odd buttons the factory
## rejects wear.

const PATCH := preload("res://patch.gdshader")
const SAFETY := Color("#ffbf1f")
const RUBBER := Color("#d63d2e")
const STEEL := Color("#aeb8c4")


static func steel(tint := Color(0.8, 0.86, 0.95), roughness := 0.2) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.metallic = 1.0
	material.metallic_specular = 0.9
	material.roughness = roughness
	return material


static func gloss(color: Color, roughness := 0.28) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.clearcoat_enabled = true
	material.clearcoat = 0.6
	material.clearcoat_roughness = 0.2
	return material


static func rubber(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.55
	material.rim_enabled = true
	material.rim = 0.3
	material.rim_tint = 0.4
	return material


static func _part(parent: Node3D, mesh: Mesh, material: Material, at: Vector3,
		turn := Vector3.ZERO) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	mesh.material = material
	part.mesh = mesh
	part.position = at
	part.rotation_degrees = turn
	parent.add_child(part)
	return part


static func _cylinder(radius: float, height: float, segments := 32) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 1
	return mesh


## The hero's rubber mallet. It is built in the hand bone's own frame: the handle runs along the
## bone's +X, and the striking face looks along +Y, the way the forearm travels as it swings. The
## Face marker sits in the middle of that face.
static func make_mallet() -> Node3D:
	var mallet := Node3D.new()
	mallet.name = "Mallet"
	mallet.position = Vector3(0.0, 0.1, 0.0)
	var wood := gloss(Color("#b8773f"), 0.5)
	_part(mallet, _cylinder(0.042, 1.3), wood, Vector3(0.5, 0.0, 0.0), Vector3(0.0, 0.0, 90.0))
	# A grip wrapped in dark rubber, and a flared knob at the end.
	_part(mallet, _cylinder(0.056, 0.36), rubber(Color("#26303a")), Vector3(0.02, 0.0, 0.0), Vector3(0.0, 0.0, 90.0))
	var knob := SphereMesh.new()
	knob.radius = 0.085
	knob.height = 0.17
	_part(mallet, knob, rubber(Color("#26303a")), Vector3(-0.2, 0.0, 0.0))
	# The head: a fat rubber barrel with steel bands, its faces along Y.
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(1.22, 0.0, 0.0)
	mallet.add_child(head)
	_part(head, _cylinder(0.215, 0.56), rubber(RUBBER), Vector3.ZERO)
	for side in [-1.0, 1.0]:
		_part(head, _cylinder(0.226, 0.07), steel(STEEL, 0.25), Vector3(0.0, 0.2 * side, 0.0))
		var cap := SphereMesh.new()
		cap.radius = 0.2
		cap.height = 0.12
		_part(head, cap, rubber(RUBBER), Vector3(0.0, 0.29 * side, 0.0))
	_part(head, _cylinder(0.222, 0.04), rubber(Color("#ffd8a0")), Vector3.ZERO)
	var face := Marker3D.new()
	face.name = "Face"
	face.position = Vector3(0.0, 0.34, 0.0)
	head.add_child(face)
	return mallet


## A hard hat for the head bone: a glossy dome, a ridge, a brim and a little lamp on the front. The
## head bone's Y runs up and Z runs to the front.
static func make_hard_hat() -> Node3D:
	var hat := Node3D.new()
	hat.name = "HardHat"
	hat.position = Vector3(0.0, 0.48, 0.0)
	hat.rotation_degrees.x = -8.0
	var shell := gloss(SAFETY, 0.22)
	var dome := SphereMesh.new()
	dome.radius = 0.38
	dome.height = 0.5
	dome.is_hemisphere = false
	_part(hat, dome, shell, Vector3(0.0, 0.07, 0.0))
	var brim := _cylinder(0.46, 0.035, 48)
	brim.top_radius = 0.43
	_part(hat, brim, shell, Vector3(0.0, -0.1, 0.03))
	var peak := BoxMesh.new()
	peak.size = Vector3(0.34, 0.03, 0.2)
	_part(hat, peak, shell, Vector3(0.0, -0.08, 0.4), Vector3(-10.0, 0.0, 0.0))
	for i in 3:
		var ridge := _cylinder(0.025, 0.7)
		_part(hat, ridge, shell, Vector3(0.0, 0.31, 0.0), Vector3(90.0, 0.0, 0.0)).scale.y = 1.0
	var lamp := _cylinder(0.075, 0.07)
	_part(hat, lamp, steel(Color(0.3, 0.32, 0.36), 0.35), Vector3(0.0, 0.14, 0.4), Vector3(90.0, 0.0, 0.0))
	var bulb := SphereMesh.new()
	bulb.radius = 0.06
	bulb.height = 0.12
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.96, 0.8)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.92, 0.7)
	glow.emission_energy_multiplier = 4.0
	_part(hat, bulb, glow, Vector3(0.0, 0.14, 0.45))
	return hat


## A stitched patch of cloth: a square with a dashed running stitch round its edge and a cross
## stitched in the middle. It sits on the plush's belly.
static func make_patch(color: Color, thread: Color, size := 0.21, tilt := 0.0) -> Node3D:
	var patch := Node3D.new()
	patch.name = "Patch"
	var mesh := QuadMesh.new()
	mesh.size = Vector2(size, size)
	var material := ShaderMaterial.new()
	material.shader = PATCH
	material.set_shader_parameter(&"cloth", color)
	material.set_shader_parameter(&"thread", thread)
	var part := _part(patch, mesh, material, Vector3.ZERO, Vector3(0.0, 0.0, tilt))
	part.name = "Cloth"
	return patch


## An odd button: a glossy disc with four holes and a cross of thread, big enough to be silly.
static func make_button(color: Color, radius := 0.075) -> Node3D:
	var button := Node3D.new()
	button.name = "Button"
	var disc := _cylinder(radius, radius * 0.4)
	var body := _part(button, disc, gloss(color, 0.18), Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
	body.name = "Disc"
	var rim := _cylinder(radius * 1.0, radius * 0.5)
	rim.top_radius = radius * 0.78
	var dark := gloss(color.darkened(0.55), 0.3)
	for dx in [-1.0, 1.0]:
		for dy in [-1.0, 1.0]:
			var hole := _cylinder(radius * 0.13, radius * 0.5, 12)
			_part(button, hole, dark, Vector3(dx, dy, 0.0) * radius * 0.3 + Vector3(0.0, 0.0, radius * 0.1), Vector3(90.0, 0.0, 0.0))
	var thread := BoxMesh.new()
	thread.size = Vector3(radius * 0.8, radius * 0.06, radius * 0.06)
	var cord := rubber(Color("#f1eadb"))
	_part(button, thread, cord, Vector3(0.0, 0.0, radius * 0.22), Vector3(0.0, 0.0, 45.0))
	var thread2 := BoxMesh.new()
	thread2.size = Vector3(radius * 0.8, radius * 0.06, radius * 0.06)
	_part(button, thread2, cord, Vector3(0.0, 0.0, radius * 0.22), Vector3(0.0, 0.0, -45.0))
	return button
