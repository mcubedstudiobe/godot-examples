class_name Scenery
extends Node3D
## A crystal mine: a tunnel of rounded rock walls that runs back into the dark, timber frames with hanging lanterns, mine-cart rails
## running away to a cart of ore, and clusters of glowing crystals set into the walls. Built from code with a seeded random
## generator, so it is the same mine every run. The plush and its rock stand on the left of the rails, a little way in from the
## camera, with the lanterns warm above them and the crystals cool behind.
##
## The tunnel runs along the z axis: the camera is at positive z and looks down it. The floor is at y = 0.

const SEED := 20261201
const WALL_SHADER := preload("res://wall.gdshader")
const GROUND_SHADER := preload("res://ground.gdshader")
const TIMBER_SHADER := preload("res://timber.gdshader")
const CRYSTAL_SHADER := preload("res://crystal.gdshader")
const MOTE_SHADER := preload("res://motes.gdshader")
const FAR := -15.0
## The rails: x of the two rails, and the sleepers' spacing.
const RAIL_X := [0.95, 1.55]
const SLEEPER_GAP := 0.56
const LANTERN_WARM := Color(1.0, 0.78, 0.5)
## Where the near timber frame stands, and the two lanterns the shot is lit by.
const NEAR_FRAME_Z := 0.3
const KEY_LANTERN_AT := Vector3(-0.1, 1.95, 0.45)
const SECOND_LANTERN_AT := Vector3(1.15, 1.95, -2.4)

var rng := RandomNumberGenerator.new()
var wall_meshes: Array[ArrayMesh] = []
var wall_material := ShaderMaterial.new()
var timber_material := ShaderMaterial.new()
var iron := StandardMaterial3D.new()
var glass := StandardMaterial3D.new()
var gold := StandardMaterial3D.new()
var key_light: OmniLight3D
var swing_clock := 0.0
var lanterns: Array[Node3D] = []


func build() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.seed = SEED
	wall_material.shader = WALL_SHADER
	timber_material.shader = TIMBER_SHADER
	iron.albedo_color = Color("#3b3f48")
	iron.metallic = 0.75
	iron.roughness = 0.45
	glass.albedo_color = Color("#ffc878")
	glass.emission_enabled = true
	glass.emission = LANTERN_WARM
	glass.emission_energy_multiplier = 1.0
	gold.albedo_color = Color("#ffbf2e")
	gold.metallic = 1.0
	gold.roughness = 0.3
	gold.emission_enabled = true
	gold.emission = Color("#7a4a08")
	gold.emission_energy_multiplier = 0.4
	for i in 6:
		wall_meshes.append(Shapes.lump(3, 100 + i * 13, Vector3(1.0, 1.0, 1.0), 0.26, 0.22, 0.0))
	_environment()
	_floor()
	_walls()
	_timber()
	_rails()
	_cart()
	_lanterns()
	_crystals()
	_fill()
	_motes()


func _process(delta: float) -> void:
	swing_clock += delta
	# The lanterns sway a little on their chains, whatever the game is doing.
	for i in lanterns.size():
		lanterns[i].rotation.z = deg_to_rad(sin(swing_clock * 1.1 + float(i) * 1.9) * 1.6)
		lanterns[i].rotation.x = deg_to_rad(sin(swing_clock * 0.8 + float(i) * 2.3) * 1.2)


func _environment() -> void:
	var material := ProceduralSkyMaterial.new()
	material.sky_top_color = Color("#2a3566")
	material.sky_horizon_color = Color("#5a5878")
	material.ground_horizon_color = Color("#4a3628")
	material.ground_bottom_color = Color("#14121a")
	material.sky_energy_multiplier = 0.9
	var sky := Sky.new()
	sky.sky_material = material
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#06070d")
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 0.7
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.85
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.2
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true
	env.fog_light_color = Color("#141a2e")
	env.fog_density = 0.045
	env.fog_aerial_perspective = 0.4
	env.ssao_enabled = true
	env.ssao_radius = 0.6
	env.ssao_intensity = 1.4
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.15
	var holder := WorldEnvironment.new()
	holder.environment = env
	add_child(holder)


func _floor() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(9.0, 24.0)
	ground.mesh = plane
	var material := ShaderMaterial.new()
	material.shader = GROUND_SHADER
	material.set_shader_parameter(&"track", Vector2(RAIL_X[0] - 0.05, RAIL_X[1] + 0.05))
	ground.material_override = material
	ground.position = Vector3(0.0, 0.0, -6.0)
	add_child(ground)


func _lump(at: Vector3, scale_to: Vector3, turn_y := 0.0, material: Material = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = wall_meshes[rng.randi() % wall_meshes.size()]
	node.material_override = material if material != null else wall_material
	node.position = at
	node.scale = scale_to
	node.rotation.y = turn_y
	add_child(node)
	return node


func _walls() -> void:
	var z := 4.0
	while z > FAR:
		for side in [-1.0, 1.0]:
			for layer in 3:
				var y := float(layer) * 1.15 - 0.2
				var size := Vector3(rng.randf_range(1.5, 2.0), rng.randf_range(1.3, 1.7), rng.randf_range(1.5, 2.0))
				_lump(Vector3(side * rng.randf_range(3.55, 3.95), y, z + rng.randf_range(-0.3, 0.3)), size, rng.randf() * TAU)
		for cx in [-2.4, 0.0, 2.4]:
			_lump(Vector3(cx + rng.randf_range(-0.3, 0.3), 3.1 + rng.randf_range(-0.1, 0.25), z + rng.randf_range(-0.3, 0.3)),
					Vector3(rng.randf_range(1.5, 2.0), rng.randf_range(1.0, 1.4), rng.randf_range(1.5, 2.0)), rng.randf() * TAU)
		z -= 1.7
	# The end of the tunnel: rock across it, with a low dark opening left in the middle.
	for cx in [-3.2, -2.0, 2.0, 3.2]:
		for layer in 3:
			_lump(Vector3(cx, float(layer) * 1.2 - 0.2, FAR + 0.3), Vector3(1.8, 1.5, 1.5), rng.randf() * TAU)
	for cx in [-1.0, 0.0, 1.0]:
		_lump(Vector3(cx, 2.4, FAR + 0.3), Vector3(1.5, 1.4, 1.5), rng.randf() * TAU)


func _box(parent: Node3D, size: Vector3, at: Vector3, turn := Vector3.ZERO, material: Material = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = material if material != null else timber_material
	node.position = at
	node.rotation_degrees = turn
	parent.add_child(node)
	return node


## Timber: a post and a cap beam close to the camera that frame the shot on the left and carry the key lantern, and frames across
## the tunnel further in, with the second lantern on the first of them.
func _timber() -> void:
	var near := Node3D.new()
	near.position = Vector3(0.0, 0.0, NEAR_FRAME_Z)
	add_child(near)
	_box(near, Vector3(0.34, 3.2, 0.34), Vector3(-1.7, 1.6, 0.0))
	_box(near, Vector3(0.3, 0.3, 4.6), Vector3(-1.7, 0.15, -0.3))
	_box(near, Vector3(0.34, 0.34, 4.6), Vector3(0.8, 3.0, 0.0), Vector3(0.0, 90.0, 0.0))
	_box(near, Vector3(0.2, 1.0, 0.2), Vector3(-1.4, 2.62, 0.0), Vector3(0.0, 0.0, -45.0))
	for z in [-2.4, -6.0, -9.6, -13.0]:
		var frame := Node3D.new()
		frame.position = Vector3(0.0, 0.0, z)
		add_child(frame)
		for side in [-1.0, 1.0]:
			_box(frame, Vector3(0.3, 3.1, 0.3), Vector3(side * 2.45, 1.55, 0.0))
			_box(frame, Vector3(0.2, 0.9, 0.2), Vector3(side * 2.05, 2.62, 0.0), Vector3(0.0, 0.0, side * 45.0))
		_box(frame, Vector3(0.34, 5.4, 0.34), Vector3(0.0, 3.1, 0.0), Vector3(0.0, 0.0, 90.0))


func _rails() -> void:
	var length := 20.0
	var z_mid := -5.5
	for x in RAIL_X:
		_box(self, Vector3(0.08, 0.09, length), Vector3(x, 0.12, z_mid), Vector3.ZERO, iron)
	var z := 3.0
	while z > FAR + 1.0:
		_box(self, Vector3(0.95, 0.07, 0.17), Vector3(( RAIL_X[0] + RAIL_X[1]) * 0.5, 0.04, z))
		z -= SLEEPER_GAP


## A wooden cart of ore on the rails, well back from the work.
func _cart() -> void:
	var cart := Node3D.new()
	cart.position = Vector3((RAIL_X[0] + RAIL_X[1]) * 0.5, 0.0, -3.6)
	add_child(cart)
	_box(cart, Vector3(0.82, 0.5, 1.15), Vector3(0.0, 0.58, 0.0))
	_box(cart, Vector3(0.9, 0.06, 1.22), Vector3(0.0, 0.84, 0.0), Vector3.ZERO, iron)
	for z in [-0.4, 0.4]:
		_box(cart, Vector3(0.86, 0.07, 0.07), Vector3(0.0, 0.58, z), Vector3.ZERO, iron)
	for side in [-1.0, 1.0]:
		for z in [-0.4, 0.4]:
			var wheel := MeshInstance3D.new()
			var disc := CylinderMesh.new()
			disc.top_radius = 0.17
			disc.bottom_radius = 0.17
			disc.height = 0.06
			disc.radial_segments = 20
			disc.rings = 1
			wheel.mesh = disc
			wheel.material_override = iron
			wheel.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			wheel.position = Vector3(side * 0.3, 0.2, z)
			cart.add_child(wheel)
	# The ore: grey lumps heaped over the top, and a few gold ones.
	for i in 10:
		var node := MeshInstance3D.new()
		node.mesh = wall_meshes[rng.randi() % wall_meshes.size()]
		node.material_override = wall_material if i % 3 != 0 else gold
		var s := rng.randf_range(0.12, 0.2)
		node.scale = Vector3(s, s * 0.8, s)
		node.position = Vector3(rng.randf_range(-0.34, 0.34), 0.84 + rng.randf_range(0.0, 0.1), rng.randf_range(-0.45, 0.45))
		node.rotation.y = rng.randf() * TAU
		cart.add_child(node)


## A lantern on a chain: a dark cage round a glowing glass, with a warm light inside.
func _lantern(at: Vector3, energy: float, reach: float, shadows := false, chain_length := 0.5) -> OmniLight3D:
	var holder := Node3D.new()
	holder.position = at
	add_child(holder)
	lanterns.append(holder)
	var chain := MeshInstance3D.new()
	var rod := CylinderMesh.new()
	rod.top_radius = 0.012
	rod.bottom_radius = 0.012
	rod.height = chain_length
	rod.radial_segments = 6
	rod.rings = 1
	chain.mesh = rod
	chain.material_override = iron
	chain.position = Vector3(0.0, 0.16 + chain_length * 0.5, 0.0)
	holder.add_child(chain)
	var body := MeshInstance3D.new()
	var profile := PackedVector2Array([Vector2(0.0, -0.17), Vector2(0.09, -0.17), Vector2(0.11, -0.12), Vector2(0.12, 0.0), Vector2(0.11, 0.1), Vector2(0.08, 0.15), Vector2(0.0, 0.16)])
	body.mesh = Lathe.mesh(profile, 14, true)
	body.material_override = glass
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(body)
	for k in 4:
		var bar := MeshInstance3D.new()
		var rod2 := CylinderMesh.new()
		rod2.top_radius = 0.008
		rod2.bottom_radius = 0.008
		rod2.height = 0.34
		rod2.radial_segments = 5
		rod2.rings = 1
		bar.mesh = rod2
		bar.material_override = iron
		var a := float(k) * TAU / 4.0 + 0.4
		bar.position = Vector3(cos(a) * 0.118, 0.0, sin(a) * 0.118)
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(bar)
	var cap := MeshInstance3D.new()
	var cap_mesh := CylinderMesh.new()
	cap_mesh.top_radius = 0.03
	cap_mesh.bottom_radius = 0.13
	cap_mesh.height = 0.08
	cap_mesh.radial_segments = 14
	cap_mesh.rings = 1
	cap.mesh = cap_mesh
	cap.material_override = iron
	cap.position = Vector3(0.0, 0.2, 0.0)
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(cap)
	var light := OmniLight3D.new()
	light.light_color = LANTERN_WARM
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.3
	light.shadow_enabled = shadows
	light.shadow_blur = 1.5
	holder.add_child(light)
	return light


func _lanterns() -> void:
	# The key: a lantern on the near beam, up and to the left of the work, with shadows so the plush and the rock sit in its light.
	key_light = _lantern(KEY_LANTERN_AT, 11.0, 9.0, true, 1.1)
	# The second hangs further in, over the rails, and warms the far side of the rock and the cart.
	_lantern(SECOND_LANTERN_AT, 6.0, 7.5, false, 1.0)
	_lantern(Vector3(-2.2, 2.6, -6.0), 2.4, 5.5)


## A cluster of crystals: hexagonal prisms with pointed tips, fanned out from `at` about `up`.
func _cluster(at: Vector3, up: Vector3, tint: Color, size: float, count: int, energy := 1.4) -> void:
	var material := ShaderMaterial.new()
	material.shader = CRYSTAL_SHADER
	material.set_shader_parameter(&"tint", tint)
	material.set_shader_parameter(&"energy", energy)
	var base := Basis.looking_at(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT, up.normalized())
	base = Basis(base.x, up.normalized(), base.x.cross(up.normalized()))
	for i in count:
		var radius := rng.randf_range(0.05, 0.09) * size
		var height := rng.randf_range(0.5, 1.0) * size * (1.2 if i == 0 else 1.0)
		var profile := PackedVector2Array([Vector2(0.0, 0.0), Vector2(radius, 0.0), Vector2(radius, height * 0.72), Vector2(radius * 0.55, height * 0.9), Vector2(0.0, height)])
		var node := MeshInstance3D.new()
		node.mesh = Lathe.mesh(profile, 6, false)
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lean := Basis(Vector3.RIGHT, rng.randf_range(-0.5, 0.5)) * Basis(Vector3.FORWARD, rng.randf_range(-0.5, 0.5)) if i > 0 else Basis.IDENTITY
		node.transform = Transform3D(base * lean * Basis(Vector3.UP, rng.randf() * TAU), at + base * Vector3(rng.randf_range(-0.14, 0.14) * size, 0.0, rng.randf_range(-0.14, 0.14) * size))
		add_child(node)


func _crystals() -> void:
	var cyan := Color(0.25, 0.8, 1.0)
	var violet := Color(0.6, 0.38, 1.0)
	var teal := Color(0.2, 1.0, 0.8)
	# Behind the rock, so their glow rims it.
	_cluster(Vector3(1.0, 0.0, -1.6), Vector3(0.1, 1.0, 0.1), cyan, 1.2, 8, 1.5)
	_cluster(Vector3(1.55, 0.0, -2.0), Vector3(0.25, 1.0, 0.0), violet, 0.8, 5, 1.4)
	_cluster(Vector3(-3.2, 0.7, -1.2), Vector3(1.0, 0.7, 0.3), violet, 1.1, 7, 1.5)
	_cluster(Vector3(3.3, 1.5, -3.2), Vector3(-1.0, 0.3, 0.1), teal, 1.1, 7, 1.5)
	_cluster(Vector3(0.4, 3.45, -3.0), Vector3(0.0, -1.0, 0.1), cyan, 0.8, 5, 1.2)
	_cluster(Vector3(-3.3, 0.2, -6.0), Vector3(1.0, 0.9, 0.0), cyan, 1.3, 8, 1.4)
	_cluster(Vector3(3.3, 0.1, -8.0), Vector3(-1.0, 1.0, 0.1), violet, 1.3, 8, 1.4)
	_cluster(Vector3(-0.6, 0.0, -11.5), Vector3(0.0, 1.0, 0.0), teal, 1.4, 8, 1.3)
	for spec in [[Vector3(1.0, 1.0, -1.1), cyan, 2.2, 4.0], [Vector3(-2.6, 1.2, -0.9), violet, 1.4, 3.6], [Vector3(2.7, 1.5, -2.7), teal, 1.3, 3.6],
			[Vector3(-2.6, 0.9, -5.6), cyan, 1.4, 4.0], [Vector3(2.6, 0.9, -7.6), violet, 1.4, 4.0]]:
		var light := OmniLight3D.new()
		light.position = spec[0]
		light.light_color = spec[1]
		light.light_energy = spec[2]
		light.omni_range = spec[3]
		light.omni_attenuation = 1.4
		light.shadow_enabled = false
		add_child(light)


## A soft warm light from the camera's side, so no shadow hides a face and the rock's front takes the lantern's colour.
func _fill() -> void:
	var fill := OmniLight3D.new()
	fill.position = Vector3(-0.4, 1.2, 3.4)
	fill.light_color = Color(1.0, 0.84, 0.68)
	fill.light_energy = 2.0
	fill.omni_range = 8.0
	fill.omni_attenuation = 1.0
	fill.shadow_enabled = false
	add_child(fill)


func _motes() -> void:
	var material := ShaderMaterial.new()
	material.shader = MOTE_SHADER
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	multi.mesh = quad
	var count := 50
	multi.instance_count = count
	for i in count:
		var size := rng.randf_range(0.01, 0.026)
		var basis := Basis.IDENTITY.scaled(Vector3.ONE * size)
		var at := Vector3(rng.randf_range(-2.8, 2.8), rng.randf_range(0.4, 2.4), rng.randf_range(-4.0, 3.0))
		multi.set_instance_transform(i, Transform3D(basis, at))
		multi.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, rng.randf()))
	var motes := MultiMeshInstance3D.new()
	motes.multimesh = multi
	motes.material_override = material
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)
