extends Node3D
## The toy factory floor after hours, built from primitives and two small shaders: a back wall with
## hazard stripes, a conveyor belt carrying plush parts, stacked crates, barrels, pipes and hanging
## work lamps. The camera side is +Z; the action stands near the origin.

const STRIPES := preload("res://stripes.gdshader")
const PARTS_SEED := 5
const BELT_YAW := -0.76
const BELT_LENGTH := 5.5
const BELT_CENTRE := Vector3(2.1, 0.0, -1.07)
const LAMP_AT := [Vector3(-3.6, 3.7, -3.2), Vector3(0.4, 3.9, -4.0), Vector3(4.2, 3.6, -3.0), Vector3(-1.2, 3.6, -2.2)]


func _ready() -> void:
	_floor()
	_wall()
	_belts()
	_crates()
	_pipes()
	for at in LAMP_AT:
		_lamp(at)


func _material(colour: Color, rough := 0.5, metal := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = rough
	material.metallic = metal
	return material


func _glow_material(colour: Color, energy: float) -> StandardMaterial3D:
	var material := _material(colour, 0.4)
	material.emission_enabled = true
	material.emission = colour
	material.emission_energy_multiplier = energy
	return material


func _stripe_material(a: Color, b: Color, bands: float, scroll := 0.0, rough := 0.45) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = STRIPES
	material.set_shader_parameter(&"colour_a", a)
	material.set_shader_parameter(&"colour_b", b)
	material.set_shader_parameter(&"bands", bands)
	material.set_shader_parameter(&"scroll", scroll)
	material.set_shader_parameter(&"roughness_amount", rough)
	return material


func _box(size: Vector3, at: Vector3, material: Material, yaw := 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.rotation.y = yaw
	add_child(node)
	return node


func _cylinder(radius: float, height: float, at: Vector3, material: Material, rotation_x := 0.0, rotation_z := 0.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 40
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.rotation = Vector3(rotation_x, 0.0, rotation_z)
	add_child(node)
	return node


func _sphere(radius: float, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 40
	mesh.rings = 20
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	add_child(node)
	return node


func _floor() -> void:
	var slab := _material(Color(0.2, 0.22, 0.28), 0.85, 0.0)
	_box(Vector3(60.0, 0.1, 40.0), Vector3(0.0, -0.05, -10.0), slab)
	# A hazard lane across the floor behind the action, and a painted safety line in front of it.
	_box(Vector3(60.0, 0.012, 0.5), Vector3(0.0, 0.003, -2.7), _stripe_material(Color("#f4c20d"), Color("#17181c"), 90.0))
	_box(Vector3(60.0, 0.012, 0.08), Vector3(0.0, 0.003, 1.6), _material(Color("#f4c20d"), 0.5))
	# The belt the rejects wait on, running back along the queue (the same way QUEUE_STEP in
	# factory.gd steps). BELT_YAW turns the belt's length onto that line.
	var belt := _stripe_material(Color("#3b4252"), Color("#262b36"), 38.0, 0.0, 0.8)
	belt.set_shader_parameter(&"slant", 0.0)
	var along := Vector3(sin(BELT_YAW), 0.0, cos(BELT_YAW))
	var across := Vector3(cos(BELT_YAW), 0.0, -sin(BELT_YAW))
	var strip := _box(Vector3(1.5, 0.03, BELT_LENGTH), BELT_CENTRE + Vector3(0.0, 0.015, 0.0), belt, BELT_YAW)
	strip.name = "QueueBelt"
	var steel := _material(Color("#8d93a0"), 0.7, 0.2)
	for side in [-1.0, 1.0]:
		var rail := _box(Vector3(0.09, 0.13, BELT_LENGTH + 0.1), BELT_CENTRE + Vector3(0.0, 0.06, 0.0) + across * side * 0.77, steel, BELT_YAW)
		rail.name = "Rail"
	assert(along.is_normalized())


func _wall() -> void:
	var wall := _material(Color(0.14, 0.22, 0.4), 0.6, 0.0)
	_box(Vector3(40.0, 12.0, 0.4), Vector3(0.0, 6.0, -7.0), wall)
	# Ribbed panels with a stripe band, so the wall reads as a wall at phone size.
	for i in range(-9, 10):
		_box(Vector3(0.12, 5.0, 0.2), Vector3(i * 1.6, 3.2, -6.75), _material(Color(0.12, 0.15, 0.22), 0.5, 0.1))
	_box(Vector3(40.0, 0.45, 0.25), Vector3(0.0, 0.95, -6.78), _stripe_material(Color("#f4c20d"), Color("#17181c"), 140.0))
	_box(Vector3(40.0, 0.45, 0.25), Vector3(0.0, 5.7, -6.78), _stripe_material(Color("#f4c20d"), Color("#17181c"), 140.0))
	# A row of little windows with a night glow behind them.
	for i in range(-5, 6):
		_box(Vector3(0.9, 0.5, 0.1), Vector3(i * 2.2 + 0.5, 4.2, -6.7), _glow_material(Color("#5a82c8"), 0.9))


func _belts() -> void:
	# The long belt along the wall, carrying plush parts to nowhere in particular.
	var rng := RandomNumberGenerator.new()
	rng.seed = PARTS_SEED
	_box(Vector3(24.0, 0.7, 1.3), Vector3(0.0, 0.35, -5.2), _material(Color(0.28, 0.31, 0.38), 0.35, 0.5))
	var tread := _stripe_material(Color("#515a6c"), Color("#2c3240"), 70.0, 0.35, 0.6)
	tread.set_shader_parameter(&"slant", 0.0)
	tread.set_shader_parameter(&"scroll", -0.5)
	_box(Vector3(24.0, 0.04, 1.1), Vector3(0.0, 0.72, -5.2), tread)
	_box(Vector3(24.0, 0.12, 0.08), Vector3(0.0, 0.78, -4.6), _material(Color("#d5dae3"), 0.2, 0.9))
	_box(Vector3(24.0, 0.12, 0.08), Vector3(0.0, 0.78, -5.8), _material(Color("#d5dae3"), 0.2, 0.9))
	for i in 9:
		var x := -9.0 + i * 2.4 + rng.randf_range(-0.3, 0.3)
		var colour := Color.from_hsv(rng.randf(), 0.55, 0.95)
		var part := _sphere(rng.randf_range(0.2, 0.3), Vector3(x, 1.0, -5.2), _material(colour, 0.75))
		part.scale = Vector3(1.0, 0.85, 1.0)
		if i % 3 == 0:
			_cylinder(0.09, 0.38, Vector3(x + 0.35, 0.93, -5.2), _material(colour, 0.75), 0.0, 1.5708)


func _crates() -> void:
	var wood := _material(Color("#b97a3d"), 0.6)
	var dark := _material(Color("#6e4421"), 0.7)
	var steel := _material(Color("#c7ccd6"), 0.3, 0.9)
	var stacks := [
		[Vector3(-3.6, 0.0, -3.2), 3, 0.2], [Vector3(-4.7, 0.0, -2.4), 2, -0.15], [Vector3(-2.6, 0.0, -4.2), 2, 0.05],
		[Vector3(5.2, 0.0, -2.6), 3, -0.12], [Vector3(6.4, 0.0, -3.6), 2, 0.25], [Vector3(4.6, 0.0, -4.4), 2, 0.0],
	]
	for stack in stacks:
		for level: int in range(stack[1]):
			var size: float = 0.9 - level * 0.08
			var at: Vector3 = stack[0] + Vector3(0.05 * level, size * 0.5 + level * 0.84, 0.0)
			_box(Vector3(size, size, size), at, wood, stack[2] + level * 0.07)
			# Slats and steel corner straps.
			for k in [-1.0, 1.0]:
				_box(Vector3(size + 0.03, 0.09, size + 0.03), at + Vector3(0.0, k * size * 0.3, 0.0), dark, stack[2] + level * 0.07)
			_box(Vector3(size + 0.04, size + 0.04, 0.05), at, steel, stack[2] + level * 0.07)
	# Barrels.
	var paint := [Color("#d94a3a"), Color("#2f6fe0"), Color("#f4c20d")]
	for i in 5:
		var at := Vector3(-6.0 + i * 0.9, 0.5, -4.4 + (i % 2) * 0.5)
		_cylinder(0.36, 1.0, at, _material(paint[i % 3], 0.35, 0.3))
		_cylinder(0.375, 0.07, at + Vector3(0.0, 0.2, 0.0), _material(Color("#c7ccd6"), 0.25, 0.9))
		_cylinder(0.375, 0.07, at + Vector3(0.0, -0.2, 0.0), _material(Color("#c7ccd6"), 0.25, 0.9))


func _pipes() -> void:
	var pipe := _material(Color("#8a93a5"), 0.25, 0.9)
	var warm := _material(Color("#d9892b"), 0.3, 0.8)
	_cylinder(0.18, 40.0, Vector3(0.0, 5.2, -6.4), pipe, 0.0, 1.5708)
	_cylinder(0.12, 40.0, Vector3(0.0, 4.8, -6.45), warm, 0.0, 1.5708)
	for i in range(-6, 7):
		_cylinder(0.24, 0.18, Vector3(i * 3.0, 5.2, -6.4), pipe, 0.0, 1.5708)


## A hanging work lamp: a cord, a cone shade, a hot bulb and a light that spills a warm pool below.
func _lamp(at: Vector3) -> void:
	_cylinder(0.015, 6.0 - at.y + 3.0, Vector3(at.x, at.y + (6.0 - at.y + 3.0) * 0.5, at.z), _material(Color(0.05, 0.05, 0.06), 0.8))
	var shade := CylinderMesh.new()
	shade.top_radius = 0.1
	shade.bottom_radius = 0.42
	shade.height = 0.36
	shade.radial_segments = 40
	shade.material = _material(Color("#d9892b"), 0.3, 0.7)
	var cone := MeshInstance3D.new()
	cone.mesh = shade
	cone.position = at
	add_child(cone)
	_sphere(0.13, at + Vector3(0.0, -0.18, 0.0), _glow_material(Color("#ffe2a8"), 5.0))
	var light := OmniLight3D.new()
	light.position = at + Vector3(0.0, -0.3, 0.0)
	light.light_color = Color("#ffcf8a")
	light.light_energy = 1.1
	light.omni_range = 7.5
	add_child(light)
