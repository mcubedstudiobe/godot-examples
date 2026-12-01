class_name Scenery
extends Node3D
## A sunny vegetable garden: a raised bed of soft soil with a plank frame, a picket fence behind it, a hedge and a shed in
## the haze, sunflowers, a watering can, a crate for the harvest, butterflies and drifting pollen under a soft blue sky.
## Built from code with a seeded random generator, so it is the same garden every run. The wind, the pollen and the
## butterflies keep moving while the game is held (this node never pauses).

const SEED := 20261201
const GRASS_SHADER := preload("res://grass.gdshader")
const SOIL_SHADER := preload("res://soil.gdshader")
const WOOD_SHADER := preload("res://wood.gdshader")
const HEDGE_SHADER := preload("res://hedge.gdshader")
const SKY_SHADER := preload("res://sky.gdshader")
const FLOWER_SHADER := preload("res://flower.gdshader")
const WING_SHADER := preload("res://wing.gdshader")
const MOTE_SHADER := preload("res://motes.gdshader")

## The raised bed: half its width and depth, where its middle is, and how high its soil stands above the lawn.
const BED_HALF := Vector2(2.5, 1.75)
const BED_Z := 0.25
const SOIL_Y := 0.26
const FENCE_Z := -2.4
const CRATE_AT := Vector3(1.38, SOIL_Y, -0.55)
const CRATE_SIZE := Vector3(0.92, 0.46, 0.6)
const CRATE_YAW := -14.0

var rng := RandomNumberGenerator.new()
var butterflies: Array[Node3D] = []
var butterfly_wings: Array[Array] = []
var clock := 0.0
var crate := Node3D.new()


func build() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.seed = SEED
	_environment()
	_lights()
	_lawn()
	_bed()
	_fence()
	_hedge()
	_shed()
	_sunflowers()
	_watering_can()
	_crate()
	_butterflies()
	_motes()


func _process(delta: float) -> void:
	clock += delta
	for i in butterflies.size():
		var b := butterflies[i]
		var t := clock * (0.45 + 0.08 * i) + float(i) * 2.1
		var home := Vector3(-1.4 + 1.3 * i, 1.25 + 0.15 * i, -1.2 - 0.25 * i)
		var at := home + Vector3(sin(t * 0.9) * 0.9, sin(t * 1.7) * 0.18, sin(t * 0.6 + 1.0) * 0.4)
		var ahead := home + Vector3(sin((t + 0.05) * 0.9) * 0.9, sin((t + 0.05) * 1.7) * 0.18, sin((t + 0.05) * 0.6 + 1.0) * 0.4)
		b.global_position = at
		b.look_at(at + (ahead - at) * 20.0 + Vector3(0.0, 0.0, 0.0), Vector3.UP)
		var flap := sin(clock * 21.0 + float(i) * 1.9)
		(butterfly_wings[i][0] as Node3D).rotation_degrees.z = 12.0 + flap * 55.0
		(butterfly_wings[i][1] as Node3D).rotation_degrees.z = 180.0 - 12.0 - flap * 55.0


func _environment() -> void:
	var sky_material := ShaderMaterial.new()
	sky_material.shader = SKY_SHADER
	var sky := Sky.new()
	sky.sky_material = sky_material
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.8
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.62
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.2
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	# A light morning haze that thickens with distance, so the hedge and the shed fall back into blue.
	env.fog_enabled = true
	env.fog_light_color = Color("#bfe0f2")
	env.fog_density = 0.004
	env.fog_sky_affect = 0.2
	env.fog_sun_scatter = 0.25
	env.fog_aerial_perspective = 0.5
	env.ssao_enabled = true
	env.ssao_radius = 0.6
	env.ssao_intensity = 1.2
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.18
	env.adjustment_saturation = 1.3
	var holder := WorldEnvironment.new()
	holder.environment = env
	add_child(holder)


## The sun is the key, warm and high on the left of the camera. A soft gold rim comes from behind, and a pale blue fill
## from the right keeps the shadow side of the plush, the turnips and the crate readable.
func _lights() -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.93, 0.8)
	sun.light_energy = 2.0
	sun.light_specular = 1.0
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 12.0
	sun.light_angular_distance = 1.2
	add_child(sun)
	sun.look_at_from_position(Vector3.ZERO, Vector3(0.6, -0.8, -0.5), Vector3.UP)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(1.0, 0.86, 0.55)
	rim.light_energy = 1.1
	rim.shadow_enabled = false
	add_child(rim)
	rim.look_at_from_position(Vector3.ZERO, Vector3(-0.45, -0.35, 0.8), Vector3.UP)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.7, 0.82, 1.0)
	fill.light_energy = 0.6
	fill.shadow_enabled = false
	add_child(fill)
	fill.look_at_from_position(Vector3.ZERO, Vector3(-0.55, -0.25, -0.8), Vector3.UP)


func _box(size: Vector3, at: Vector3, material: Material, turn := Vector3.ZERO, parent: Node3D = null, shadows := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = at
	m.rotation_degrees = turn
	m.material_override = material
	if not shadows:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent != null else self).add_child(m)
	return m


func _cylinder(top: float, bottom: float, height: float, at: Vector3, material: Material, turn := Vector3.ZERO, parent: Node3D = null, segments := 20) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = segments
	c.rings = 1
	m.mesh = c
	m.position = at
	m.rotation_degrees = turn
	m.material_override = material
	(parent if parent != null else self).add_child(m)
	return m


func _sphere(radius: float, at: Vector3, material: Material, squash := 1.0, parent: Node3D = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0 * squash
	s.radial_segments = 24
	s.rings = 12
	m.mesh = s
	m.position = at
	m.material_override = material
	(parent if parent != null else self).add_child(m)
	return m


func _standard(color: Color, roughness := 0.6, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


func _wood(tint: Color, plank := 0.12, grain := 0.35) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = WOOD_SHADER
	m.set_shader_parameter(&"tint", tint)
	m.set_shader_parameter(&"plank", plank)
	m.set_shader_parameter(&"grain", grain)
	return m


func _lawn() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = GRASS_SHADER
	var plane := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(60.0, 40.0)
	plane.mesh = mesh
	plane.position = Vector3(0.0, 0.0, -8.0)
	plane.material_override = mat
	add_child(plane)
	# A strip of flat stepping stones along the front of the bed.
	var stone := _standard(Color("#cfc7b6"), 0.85)
	for i in 9:
		var x := -4.2 + float(i) * 1.05 + rng.randf_range(-0.08, 0.08)
		var m := _cylinder(0.42, 0.44, 0.04, Vector3(x, 0.02, 1.95 + rng.randf_range(-0.05, 0.05)), stone, Vector3.ZERO, null, 28)
		m.scale = Vector3(1.0, 1.0, 0.7)


## The bed: four plank walls, a soil top a little below their upper edge, and a darker lip of soil inside the frame.
func _bed() -> void:
	var soil := ShaderMaterial.new()
	soil.shader = SOIL_SHADER
	var top := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = BED_HALF * 2.0
	top.mesh = plane
	top.position = Vector3(0.0, SOIL_Y, BED_Z)
	top.material_override = soil
	add_child(top)
	var plank := _wood(Color(0.7, 0.5, 0.3), 0.16, 0.4)
	var wall := 0.07
	var height := SOIL_Y + 0.06
	_box(Vector3(BED_HALF.x * 2.0 + wall * 2.0, height, wall), Vector3(0.0, height * 0.5, BED_Z + BED_HALF.y + wall * 0.5), plank)
	_box(Vector3(BED_HALF.x * 2.0 + wall * 2.0, height, wall), Vector3(0.0, height * 0.5, BED_Z - BED_HALF.y - wall * 0.5), plank)
	_box(Vector3(wall, height, BED_HALF.y * 2.0), Vector3(BED_HALF.x + wall * 0.5, height * 0.5, BED_Z), plank)
	_box(Vector3(wall, height, BED_HALF.y * 2.0), Vector3(-BED_HALF.x - wall * 0.5, height * 0.5, BED_Z), plank)
	# A rounded cap along the top edge of the front wall.
	_box(Vector3(BED_HALF.x * 2.0 + wall * 3.0, 0.03, wall * 1.9), Vector3(0.0, height + 0.01, BED_Z + BED_HALF.y + wall * 0.5), _wood(Color(0.78, 0.58, 0.36), 0.2, 0.3))


func _fence() -> void:
	var picket := _standard(Color("#d9d2c0"), 0.7)
	picket.rim_enabled = true
	picket.rim = 0.15
	picket.rim_tint = 0.4
	var shape := ArrayMesh.new()
	var width := 0.11
	var height := 0.95
	var point := 0.16
	var depth := 0.03
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var front := [Vector3(-width, 0.0, depth), Vector3(width, 0.0, depth), Vector3(width, height, depth), Vector3(0.0, height + point, depth), Vector3(-width, height, depth)]
	var back := [Vector3(-width, 0.0, -depth), Vector3(width, 0.0, -depth), Vector3(width, height, -depth), Vector3(0.0, height + point, -depth), Vector3(-width, height, -depth)]
	for tri in [[0, 1, 2], [0, 2, 4], [2, 3, 4]]:
		st.set_normal(Vector3(0.0, 0.0, 1.0))
		for k in 3:
			st.add_vertex(front[tri[k]])
	for tri in [[0, 2, 1], [0, 4, 2], [2, 4, 3]]:
		st.set_normal(Vector3(0.0, 0.0, -1.0))
		for k in 3:
			st.add_vertex(back[tri[k]])
	for i in 5:
		var j := (i + 1) % 5
		var edge := (front[j] as Vector3) - (front[i] as Vector3)
		var n := Vector3(edge.y, -edge.x, 0.0).normalized()
		for v in [front[i], back[i], back[j], front[i], back[j], front[j]]:
			st.set_normal(n)
			st.add_vertex(v)
	shape = st.commit()
	shape.surface_set_material(0, picket)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = shape
	var count := 64
	multi.instance_count = count
	for i in count:
		var x := -7.0 + float(i) * (14.0 / float(count - 1))
		var lean := rng.randf_range(-1.2, 1.2)
		var h := rng.randf_range(0.96, 1.04)
		var basis := Basis.from_euler(Vector3(0.0, 0.0, deg_to_rad(lean))).scaled(Vector3(1.0, h, 1.0))
		multi.set_instance_transform(i, Transform3D(basis, Vector3(x, 0.0, FENCE_Z)))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	add_child(instance)
	var rail := _standard(Color("#e9e0cc"), 0.75)
	for y in [0.3, 0.7]:
		_box(Vector3(14.4, 0.07, 0.05), Vector3(0.0, y, FENCE_Z - 0.05), rail)
	for x in [-6.5, -3.2, 0.1, 3.4, 6.7]:
		_box(Vector3(0.12, 1.0, 0.1), Vector3(x, 0.5, FENCE_Z - 0.1), rail)


func _hedge() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = HEDGE_SHADER
	for i in 12:
		var x := -9.0 + float(i) * 1.7 + rng.randf_range(-0.3, 0.3)
		var r := rng.randf_range(1.0, 1.5)
		var blob := _sphere(r, Vector3(x, r * 0.8, -5.2 + rng.randf_range(-0.4, 0.4)), mat, 0.9)
		blob.scale.x = 1.35
	# Two rounder trees further back, so the skyline is not a straight hedge.
	var crown := ShaderMaterial.new()
	crown.shader = HEDGE_SHADER
	crown.set_shader_parameter(&"base", Color(0.12, 0.36, 0.16))
	var trunk := _standard(Color("#6a4528"), 0.9)
	for x in [-5.4, 6.1]:
		_cylinder(0.2, 0.28, 2.6, Vector3(x, 1.3, -9.0), trunk)
		_sphere(2.2, Vector3(x, 3.8, -9.0), crown, 0.9)


func _shed() -> void:
	var shed := Node3D.new()
	add_child(shed)
	shed.position = Vector3(3.6, 0.0, -7.0)
	shed.rotation_degrees.y = -8.0
	var wall := _wood(Color(0.78, 0.3, 0.24), 0.25, 0.3)
	_box(Vector3(3.2, 2.2, 2.4), Vector3(0.0, 1.1, 0.0), wall, Vector3.ZERO, shed)
	var roof := _standard(Color("#5d4a3a"), 0.85)
	var prism := MeshInstance3D.new()
	var p := PrismMesh.new()
	p.size = Vector3(3.7, 1.0, 2.8)
	prism.mesh = p
	prism.position = Vector3(0.0, 2.7, 0.0)
	prism.material_override = roof
	shed.add_child(prism)
	_box(Vector3(0.8, 1.6, 0.05), Vector3(-0.7, 0.8, 1.22), _standard(Color("#d9d2c0"), 0.7), Vector3.ZERO, shed)
	var glass := _standard(Color("#9fd3ec"), 0.2)
	glass.emission_enabled = true
	glass.emission = Color("#9fd3ec")
	glass.emission_energy_multiplier = 0.4
	_box(Vector3(0.75, 0.7, 0.05), Vector3(0.85, 1.35, 1.22), glass, Vector3.ZERO, shed)


func _sunflowers() -> void:
	var stem := _standard(Color("#4f8a2a"), 0.7)
	var leaf := _standard(Color("#4a9a2c"), 0.7)
	for spot in [Vector2(-2.9, 1.95), Vector2(-1.55, 2.05), Vector2(2.05, 1.9), Vector2(3.3, 2.0), Vector2(-4.1, 1.8)]:
		var height := rng.randf_range(1.9, 2.4)
		var flower := Node3D.new()
		add_child(flower)
		flower.position = Vector3(spot.x, 0.0, FENCE_Z + 0.45)
		_cylinder(0.035, 0.05, height, Vector3(0.0, height * 0.5, 0.0), stem, Vector3.ZERO, flower, 10)
		for k in 3:
			var l := _sphere(0.2, Vector3(0.0, 0.5 + 0.45 * k, 0.0), leaf, 0.12, flower)
			l.position += Vector3(0.16 if k % 2 == 0 else -0.16, 0.0, 0.0)
			l.scale = Vector3(1.4, 0.1, 0.8)
		var head := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(0.62, 0.62)
		head.mesh = quad
		var m := ShaderMaterial.new()
		m.shader = FLOWER_SHADER
		head.material_override = m
		head.position = Vector3(0.0, height + 0.04, 0.06)
		head.rotation_degrees = Vector3(-8.0, rng.randf_range(-12.0, 12.0), 0.0)
		flower.add_child(head)


func _watering_can() -> void:
	var can := Node3D.new()
	add_child(can)
	can.position = Vector3(-1.75, SOIL_Y, -0.55)
	can.rotation_degrees.y = 28.0
	var metal := _standard(Color("#3fa6a0"), 0.35, 0.5)
	var body := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.2, 0.0), Vector2(0.215, 0.03), Vector2(0.215, 0.3), Vector2(0.2, 0.33), Vector2(0.0, 0.33)])
	var b := MeshInstance3D.new()
	b.mesh = Lathe.mesh(body, 36, true)
	b.material_override = metal
	can.add_child(b)
	_cylinder(0.02, 0.035, 0.42, Vector3(0.3, 0.3, 0.0), metal, Vector3(0.0, 0.0, -48.0), can, 12)
	var rose := _cylinder(0.065, 0.045, 0.05, Vector3(0.49, 0.5, 0.0), metal, Vector3(0.0, 0.0, -48.0), can, 18)
	rose.name = "Rose"
	var handle := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.15
	ring.outer_radius = 0.18
	handle.mesh = ring
	handle.material_override = metal
	handle.position = Vector3(-0.2, 0.3, 0.0)
	handle.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	handle.scale = Vector3(0.9, 1.0, 1.0)
	can.add_child(handle)


## An open crate for the harvest, set on the bed to the plush's left.
func _crate() -> void:
	add_child(crate)
	crate.position = CRATE_AT
	crate.rotation_degrees.y = CRATE_YAW
	var plank := _wood(Color(0.78, 0.6, 0.36), 0.15, 0.4)
	var t := 0.035
	var s := CRATE_SIZE
	_box(Vector3(s.x, t, s.z), Vector3(0.0, t * 0.5, 0.0), plank, Vector3.ZERO, crate)
	_box(Vector3(s.x, s.y, t), Vector3(0.0, s.y * 0.5, s.z * 0.5 - t * 0.5), plank, Vector3.ZERO, crate)
	_box(Vector3(s.x, s.y, t), Vector3(0.0, s.y * 0.5, -s.z * 0.5 + t * 0.5), plank, Vector3.ZERO, crate)
	_box(Vector3(t, s.y, s.z), Vector3(s.x * 0.5 - t * 0.5, s.y * 0.5, 0.0), plank, Vector3.ZERO, crate)
	_box(Vector3(t, s.y, s.z), Vector3(-s.x * 0.5 + t * 0.5, s.y * 0.5, 0.0), plank, Vector3.ZERO, crate)
	for corner in [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]:
		_box(Vector3(0.06, s.y + 0.02, 0.06), Vector3(corner.x * (s.x * 0.5 - 0.03), s.y * 0.5, corner.z * (s.z * 0.5 - 0.03)), _wood(Color(0.62, 0.45, 0.26), 0.15, 0.4), Vector3.ZERO, crate)


## Where the n-th turnip in the crate rests, in the world: a loose pile seeded from the count.
func crate_slot(n: int) -> Vector3:
	var local := Vector3.ZERO
	match n % 6:
		0: local = Vector3(-0.22, 0.15, -0.08)
		1: local = Vector3(0.16, 0.15, 0.1)
		2: local = Vector3(0.0, 0.15, -0.14)
		3: local = Vector3(-0.15, 0.3, 0.08)
		4: local = Vector3(0.2, 0.3, -0.05)
		_: local = Vector3(0.0, 0.34, 0.02)
	return crate.to_global(local + Vector3(0.0, 0.0, 0.0))


func _butterflies() -> void:
	var colours := [Color(1.0, 0.72, 0.15), Color(0.98, 0.98, 0.92), Color(0.9, 0.35, 0.5)]
	for i in colours.size():
		var b := Node3D.new()
		add_child(b)
		var quad := QuadMesh.new()
		quad.size = Vector2(0.12, 0.12)
		var wings: Array[Node3D] = []
		for side in 2:
			var pivot := Node3D.new()
			b.add_child(pivot)
			var wing := MeshInstance3D.new()
			wing.mesh = quad
			var m := ShaderMaterial.new()
			m.shader = WING_SHADER
			m.set_shader_parameter(&"colour", colours[i])
			wing.material_override = m
			wing.position = Vector3(0.06, 0.0, 0.0)
			wing.rotation_degrees.x = -90.0
			pivot.add_child(wing)
			wings.append(pivot)
		butterflies.append(b)
		butterfly_wings.append(wings)


func _motes() -> void:
	var count := 160
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mat := ShaderMaterial.new()
	mat.shader = MOTE_SHADER
	quad.material = mat
	multimesh.mesh = quad
	multimesh.instance_count = count
	for i in count:
		var size := rng.randf_range(0.014, 0.03)
		var at := Vector3(rng.randf_range(-2.8, 2.8), rng.randf_range(0.3, 2.6), rng.randf_range(-2.0, 1.8))
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(size, size, size)), at))
		multimesh.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, rng.randf()))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.extra_cull_margin = 100.0
	add_child(instance)
