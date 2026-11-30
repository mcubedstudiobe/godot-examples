extends Node3D
## The frozen lake at dawn, built from primitives and a few small shaders: a glossy ice sheet, snow
## banks and pines along the shore, three ridges of far mountains, and a small ice-fishing camp. The
## camera side is +Z; the two holders and their tiles stand near the origin.

const Props := preload("res://props.gd")
const ICE := preload("res://ice.gdshader")
const RIDGE := preload("res://ridge.gdshader")
const TREE_SEED := 7
const SHORE_Z := -16.0

var ice_material := ShaderMaterial.new()


func _ready() -> void:
	ice_material.shader = ICE
	_ice()
	_snow()
	_ridges()
	_pines()
	_camp()


## The ice material the tiles share, so a tile and the lake around it are the same ice.
func make_ice(crack_reach := 0.8, seed := 0.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = ICE
	material.set_shader_parameter(&"crack_reach", crack_reach)
	material.set_shader_parameter(&"seed", seed)
	return material


func _ice() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(90.0, 90.0)
	plane.subdivide_width = 1
	plane.subdivide_depth = 1
	var sheet := make_ice()
	sheet.set_shader_parameter(&"shallow", Color(0.2, 0.46, 0.64))
	sheet.set_shader_parameter(&"deep", Color(0.05, 0.15, 0.32))
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.material_override = sheet
	node.position = Vector3(0.0, 0.0, SHORE_Z + 45.0)
	node.name = "IceSheet"
	add_child(node)


func _snow_material() -> StandardMaterial3D:
	var material := Props.material(Color("#dfe6f6"), 0.8)
	material.rim_enabled = true
	material.rim = 0.35
	material.rim_tint = 0.5
	material.emission_enabled = true
	material.emission = Color("#9fb8e8")
	material.emission_energy_multiplier = 0.06
	return material


func _snow() -> void:
	var snow := _snow_material()
	# The far shore: a wide plain of snow with gentle drifts, which the pines stand on.
	var plain := PlaneMesh.new()
	plain.size = Vector2(240.0, 100.0)
	var node := MeshInstance3D.new()
	node.mesh = plain
	node.material_override = snow
	node.position = Vector3(0.0, 0.02, SHORE_Z - 50.0)
	add_child(node)
	var rng := RandomNumberGenerator.new()
	rng.seed = TREE_SEED
	for i in 26:
		var drift := Props.sphere(1.0, 40)
		var at := Vector3(-24.0 + i * 1.95 + rng.randf_range(-0.6, 0.6), 0.0, SHORE_Z + rng.randf_range(-1.4, 0.6))
		Props.part(self, drift, snow, at, Vector3.ZERO, Vector3(rng.randf_range(1.8, 3.2), rng.randf_range(0.28, 0.62), rng.randf_range(0.9, 1.5)))
	# Mounds at the edges of the frame, so the ice has a border near the camera too.
	for at in [Vector3(-3.7, 0.0, 1.3), Vector3(3.9, 0.0, 1.8), Vector3(-4.6, 0.0, -1.2), Vector3(4.8, 0.0, -1.0)]:
		Props.part(self, Props.sphere(1.0, 48), snow, at, Vector3.ZERO, Vector3(1.5, 0.34, 1.1))


func _ridges() -> void:
	var layers := [
		[-118.0, 62.0, 0.5, Color("#f6bfc6"), Color("#a9a8d6"), Color("#ffe0d8"), 1.0, 1.1],
		[-96.0, 50.0, 0.42, Color("#d3a9cf"), Color("#8890c8"), Color("#ffd0cb"), 8.0, 1.3],
		[-76.0, 38.0, 0.36, Color("#b3a2cc"), Color("#6877b6"), Color("#ffc4be"), 15.0, 1.6],
	]
	for layer in layers:
		var quad := QuadMesh.new()
		quad.size = Vector2(layer[1] * 3.0, layer[1])
		var material := ShaderMaterial.new()
		material.shader = RIDGE
		material.set_shader_parameter(&"foot", layer[3])
		material.set_shader_parameter(&"body", layer[4])
		material.set_shader_parameter(&"lit", layer[5])
		material.set_shader_parameter(&"peak_height", layer[2])
		material.set_shader_parameter(&"seed", layer[6])
		material.set_shader_parameter(&"roughness_scale", layer[7] * 3.0)
		var node := MeshInstance3D.new()
		node.mesh = quad
		node.material_override = material
		node.position = Vector3(0.0, layer[1] * 0.5 - 2.0, layer[0])
		node.name = "Ridge"
		add_child(node)


func _pines() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = TREE_SEED + 1
	# A dense stand on the far shore.
	for row in 3:
		for i in 22:
			var at := Vector3(-22.0 + i * 2.0 + rng.randf_range(-0.9, 0.9) + row * 0.7, 0.0, SHORE_Z - 1.0 - row * 3.2 + rng.randf_range(-0.8, 0.8))
			var pine := Props.make_pine(rng.randf_range(4.2, 7.0))
			pine.position = at
			pine.rotation.y = rng.randf() * TAU
			add_child(pine)
	# A few close enough to read as trees at the edges of the camp.
	for spec in [[Vector3(-6.2, 0.0, -5.4), 4.0], [Vector3(6.6, 0.0, -5.0), 4.6], [Vector3(-8.0, 0.0, -2.0), 3.2], [Vector3(8.4, 0.0, -2.6), 3.6]]:
		var pine := Props.make_pine(spec[1])
		pine.position = spec[0]
		pine.rotation.y = rng.randf() * TAU
		add_child(pine)


func _camp() -> void:
	var hut := Props.make_hut()
	hut.position = Vector3(-4.6, 0.0, -3.4)
	hut.rotation_degrees.y = 24.0
	add_child(hut)
	var stool := Props.make_stool(Color("#c98a4b"))
	stool.position = Vector3(-3.1, 0.0, -1.8)
	stool.rotation_degrees.y = 30.0
	add_child(stool)
	var bucket := Props.make_bucket(Color("#e9a23a"))
	bucket.position = Vector3(-2.65, 0.0, -1.5)
	bucket.rotation_degrees.y = -20.0
	add_child(bucket)
	var spare := Props.make_bucket(Color("#4aa3c7"))
	spare.position = Vector3(3.2, 0.0, -2.0)
	add_child(spare)
	# Nearer the camera, so a tall (phone) frame has a camp in its foreground rather than bare ice.
	# A wide frame would only see them crowding the bottom edge, so they appear in a tall one only.
	var tall := get_viewport().get_visible_rect().size
	if tall.y <= tall.x:
		return
	var near_stool := Props.make_stool(Color("#b9763d"))
	near_stool.position = Vector3(-0.62, 0.0, 2.35)
	near_stool.rotation_degrees.y = -35.0
	add_child(near_stool)
	var near_bucket := Props.make_bucket(Color("#4aa3c7"))
	near_bucket.position = Vector3(0.55, 0.0, 2.5)
	near_bucket.rotation_degrees.y = 25.0
	add_child(near_bucket)
