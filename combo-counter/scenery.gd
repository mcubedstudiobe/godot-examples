class_name Scenery
extends Node3D
## The rooftop boxing gym at sunset: a wooden deck, a ring mat with ropes along its back and sides, a heavy bag,
## string lights, a railing, and a toy city of pastel blocks stretching away under a low orange sun. Built from
## code with a seeded random generator, so it is the same rooftop every run.

const SEED := 20261201
const CITY_SHADER := preload("res://city.gdshader")
const DECK_SHADER := preload("res://deck.gdshader")
const MOTE_SHADER := preload("res://motes.gdshader")

## The ring's ropes run along its back (z = RING_BACK_Z) and sides; its front is open to the camera.
const RING_BACK_Z := -1.55
const RING_FRONT_Z := 1.9
const RING_HALF_WIDTH := 5.5
const ROPE_HEIGHTS := [0.5, 0.88, 1.26]
const RAIL_Z := -3.7
const PALETTE := [Color("#f4a58a"), Color("#8fd3c8"), Color("#f7d488"), Color("#b9a2e8"), Color("#f08a9b"), Color("#9ec4f2"), Color("#e8c9a0")]

var rng := RandomNumberGenerator.new()
var bag: Node3D
var swing_time := 0.0
var sun := DirectionalLight3D.new()
var lamp_rim := DirectionalLight3D.new()


func build() -> void:
	rng.seed = SEED
	_environment()
	_lights()
	_deck()
	_ring()
	_bag()
	_string_lights()
	_railing()
	_city()
	_clouds()
	_props()
	_motes()


func _process(delta: float) -> void:
	swing_time += delta
	if bag != null:
		bag.rotation_degrees = Vector3(sin(swing_time * 0.7) * 1.4, 0.0, sin(swing_time * 0.93 + 1.0) * 2.6)


func _environment() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#3b3a86")
	sky_material.sky_horizon_color = Color("#ff9b74")
	sky_material.sky_curve = 0.22
	sky_material.ground_horizon_color = Color("#d9778a")
	sky_material.ground_bottom_color = Color("#4a3566")
	sky_material.sun_angle_max = 24.0
	sky_material.sun_curve = 0.12
	var sky := Sky.new()
	sky.sky_material = sky_material
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.9
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_strength = 1.0
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	# Depth haze: the far city fades into the sunset, and a low layer of mist lies over the streets.
	env.fog_enabled = true
	env.fog_light_color = Color("#ff9c78")
	env.fog_density = 0.011
	env.fog_sky_affect = 0.35
	env.fog_sun_scatter = 0.35
	env.fog_aerial_perspective = 0.55
	env.fog_height = -2.0
	env.fog_height_density = 0.045
	env.ssao_enabled = true
	env.ssao_radius = 0.7
	env.ssao_intensity = 1.5
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.05
	env.adjustment_saturation = 1.12
	var holder := WorldEnvironment.new()
	holder.environment = env
	add_child(holder)


## The sun is the rim: low and orange, behind the fighters. The key is a soft warm light from the front left that
## lights the faces, and a small cool fill from the right keeps the shadow side readable.
func _lights() -> void:
	sun.light_color = Color(1.0, 0.62, 0.34)
	sun.light_energy = 3.0
	sun.light_specular = 1.4
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 14.0
	sun.light_angular_distance = 0.9
	add_child(sun)
	sun.look_at_from_position(Vector3.ZERO, Vector3(0.42, -0.2, 0.88), Vector3.UP)
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.86, 0.72)
	key.light_energy = 1.25
	key.shadow_enabled = false
	add_child(key)
	key.look_at_from_position(Vector3.ZERO, Vector3(0.45, -0.5, -0.75), Vector3.UP)
	lamp_rim.light_color = Color(0.7, 0.72, 1.0)
	lamp_rim.light_energy = 0.45
	add_child(lamp_rim)
	lamp_rim.look_at_from_position(Vector3.ZERO, Vector3(-0.7, -0.25, -0.5), Vector3.UP)


func _box(size: Vector3, at: Vector3, material: Material, shadows := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = at
	m.material_override = material
	if not shadows:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func _cylinder(top: float, bottom: float, height: float, at: Vector3, material: Material, turn := Vector3.ZERO, parent: Node3D = null, segments := 24) -> MeshInstance3D:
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


func _standard(color: Color, roughness := 0.6, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


func _glowing(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


func _deck() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = DECK_SHADER
	var plane := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(26.0, 9.2)
	plane.mesh = mesh
	plane.position = Vector3(0.0, 0.0, -1.0)
	plane.material_override = mat
	add_child(plane)
	var ground := StaticBody3D.new()
	ground.add_to_group(&"floor")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(26.0, 1.0, 9.2)
	shape.shape = box
	ground.add_child(shape)
	ground.position = Vector3(0.0, -0.5, -1.0)
	add_child(ground)


## A ring mat laid on the deck with four posts and three ropes (red, white, blue) along the back and the sides.
func _ring() -> void:
	var canvas := _standard(Color("#3a5fb0"), 0.85)
	var border := _standard(Color("#f4efe4"), 0.8)
	var depth := RING_FRONT_Z - RING_BACK_Z
	var mid_z := (RING_FRONT_Z + RING_BACK_Z) * 0.5
	_box(Vector3(RING_HALF_WIDTH * 2.0 + 0.4, 0.035, depth + 0.4), Vector3(0.0, 0.0175, mid_z), border, false)
	_box(Vector3(RING_HALF_WIDTH * 2.0, 0.045, depth), Vector3(0.0, 0.0225, mid_z), canvas, false)
	var rope_colours := [Color("#e23a3a"), Color("#f4efe4"), Color("#3a6fe2")]
	var post := _standard(Color("#2a2f44"), 0.4, 0.6)
	var pad := _standard(Color("#e23a3a"), 0.6)
	for sx in [-1.0, 1.0]:
		for z in [RING_BACK_Z, RING_FRONT_Z]:
			_cylinder(0.055, 0.055, 1.55, Vector3(sx * RING_HALF_WIDTH, 0.775, z), post).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for level in 3:
				_box(Vector3(0.16, 0.2, 0.16), Vector3(sx * RING_HALF_WIDTH * 0.985, ROPE_HEIGHTS[level], z + (0.02 if z == RING_BACK_Z else -0.02)), pad, false)
	for level in 3:
		var rope := _standard(rope_colours[level], 0.5)
		var y: float = ROPE_HEIGHTS[level]
		# The back rope runs along X; the side ropes run along Z.
		_cylinder(0.022, 0.022, RING_HALF_WIDTH * 2.0, Vector3(0.0, y, RING_BACK_Z), rope, Vector3(0.0, 0.0, 90.0), null, 12).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for sx in [-1.0, 1.0]:
			_cylinder(0.022, 0.022, depth, Vector3(sx * RING_HALF_WIDTH, y, mid_z), rope, Vector3(90.0, 0.0, 0.0), null, 12).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A heavy bag on a chain from a frame behind the ring. It sways a little, so the scene keeps moving.
func _bag() -> void:
	var frame := _standard(Color("#2a2f44"), 0.4, 0.6)
	var x := -1.95
	var z := -2.35
	_cylinder(0.05, 0.05, 2.85, Vector3(x - 0.7, 1.425, z), frame)
	_cylinder(0.05, 0.05, 2.85, Vector3(x + 0.7, 1.425, z), frame)
	_cylinder(0.045, 0.045, 1.5, Vector3(x, 2.85, z), frame, Vector3(0.0, 0.0, 90.0))
	bag = Node3D.new()
	bag.position = Vector3(x, 2.8, z)
	add_child(bag)
	var profile := PackedVector2Array()
	for p in [[0.0, -1.18], [0.1, -1.17], [0.17, -1.12], [0.2, -1.0], [0.205, -0.6], [0.2, -0.2], [0.19, -0.05], [0.14, -0.0], [0.0, 0.0]]:
		profile.append(Vector2(p[0], p[1]))
	var leather := Gear.gloss(Color("#b82a2a"), 0.5, 0.3)
	leather.cull_mode = BaseMaterial3D.CULL_DISABLED
	Gear.part(bag, Lathe.revolve(profile, 36), leather, Vector3.ZERO)
	_cylinder(0.212, 0.212, 0.09, Vector3(0.0, -0.4, 0.0), _standard(Color("#f4efe4"), 0.7), Vector3.ZERO, bag, 36)
	_cylinder(0.212, 0.212, 0.09, Vector3(0.0, -0.8, 0.0), _standard(Color("#f4efe4"), 0.7), Vector3.ZERO, bag, 36)
	_cylinder(0.01, 0.01, 0.62, Vector3(0.0, 0.31, 0.0), _standard(Color("#9aa0b0"), 0.3, 0.9), Vector3.ZERO, bag, 8)


## A string of warm bulbs hung between two poles behind the fighters, sagging in the middle.
func _string_lights() -> void:
	var pole := _standard(Color("#2a2f44"), 0.4, 0.6)
	var wire := _standard(Color("#15121f"), 0.8)
	var z := -2.0
	var left := Vector3(-3.1, 3.35, z)
	var right := Vector3(3.1, 3.25, z)
	_cylinder(0.045, 0.05, left.y, Vector3(left.x, left.y * 0.5, z), pole)
	_cylinder(0.045, 0.05, right.y, Vector3(right.x, right.y * 0.5, z), pole)
	var tints := [Color("#ffc46b"), Color("#ff8f6b"), Color("#fff0c0"), Color("#ff7aa8")]
	var bulbs := 19
	var previous := left
	for i in range(1, bulbs + 1):
		var f := float(i) / float(bulbs)
		var point := left.lerp(right, f)
		point.y -= sin(f * PI) * 0.55
		var mid := (previous + point) * 0.5
		var span := previous.distance_to(point)
		var piece := _box(Vector3(span, 0.012, 0.012), mid, wire, false)
		piece.rotation.z = atan2(point.y - previous.y, point.x - previous.x)
		previous = point
		if i < bulbs:
			var bulb := MeshInstance3D.new()
			var m := SphereMesh.new()
			m.radius = 0.06
			m.height = 0.12
			bulb.mesh = m
			bulb.material_override = _glowing(tints[i % tints.size()], 3.2)
			bulb.position = point + Vector3(0.0, -0.07, 0.0)
			bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(bulb)
	for x in [-1.3, 1.3]:
		var glow := OmniLight3D.new()
		glow.light_color = Color(1.0, 0.78, 0.5)
		glow.light_energy = 0.9
		glow.omni_range = 3.5
		glow.position = Vector3(x, 2.5, z + 0.4)
		add_child(glow)


## A slim railing along the roof's edge, so the toy city stays in view through it.
func _railing() -> void:
	var rail := _standard(Color("#33405c"), 0.4, 0.6)
	var x := -9.0
	while x <= 9.0:
		_box(Vector3(0.05, 1.0, 0.05), Vector3(x, 0.5, RAIL_Z), rail, false)
		x += 0.9
	_box(Vector3(18.0, 0.06, 0.1), Vector3(0.0, 1.0, RAIL_Z), rail, false)
	_box(Vector3(18.0, 0.035, 0.05), Vector3(0.0, 0.55, RAIL_Z), rail, false)
	_box(Vector3(18.0, 0.18, 0.3), Vector3(0.0, 0.09, RAIL_Z - 0.1), _standard(Color("#a9a1b8"), 0.9))
	_box(Vector3(26.0, 0.4, 0.4), Vector3(0.0, -0.2, RAIL_Z - 0.2), _standard(Color("#a9a1b8"), 0.9))


## The toy city: pastel blocks in rows going away from the roof, nearer rows lower so the roofs show, farther rows
## taller so they make a skyline, some with a cone, dome or tank on top.
func _city() -> void:
	var z := -9.0
	var row := 0
	while z > -110.0:
		var x := -80.0 + rng.randf_range(0.0, 4.0)
		while x < 80.0:
			var width := rng.randf_range(3.5, 9.0)
			var depth := rng.randf_range(4.0, 9.0)
			var top := rng.randf_range(-9.0, 1.0) + float(row) * rng.randf_range(0.5, 2.4)
			var height := top + 60.0
			var mat := ShaderMaterial.new()
			mat.shader = CITY_SHADER
			var colour: Color = PALETTE[rng.randi() % PALETTE.size()]
			mat.set_shader_parameter(&"base", colour)
			mat.set_shader_parameter(&"seed", rng.randf() * 50.0)
			mat.set_shader_parameter(&"lit_share", rng.randf_range(0.25, 0.65))
			var block := _box(Vector3(width, height, depth), Vector3(x + width * 0.5, top - height * 0.5, z - depth * 0.5), mat, false)
			block.name = "Block%d" % get_child_count()
			_roof(Vector3(x + width * 0.5, top, z - depth * 0.5), width, depth, colour)
			x += width + rng.randf_range(0.5, 2.5)
		z -= rng.randf_range(7.0, 11.0)
		row += 1


func _roof(at: Vector3, width: float, depth: float, colour: Color) -> void:
	var kind := rng.randi() % 5
	var trim := _standard(colour.darkened(0.25), 0.8)
	_box(Vector3(width + 0.2, 0.25, depth + 0.2), at + Vector3(0.0, 0.1, 0.0), trim, false)
	match kind:
		0:
			var cone := _cylinder(0.0, minf(width, depth) * 0.45, minf(width, depth) * 0.7, at + Vector3(0.0, minf(width, depth) * 0.35 + 0.2, 0.0), _standard(colour.darkened(0.35), 0.7), Vector3.ZERO, null, 20)
			cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		1:
			var tank := _cylinder(0.9, 0.9, 1.4, at + Vector3(0.0, 1.0, 0.0), _standard(Color("#8a6a58"), 0.8), Vector3.ZERO, null, 16)
			tank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		2:
			var mast := _cylinder(0.04, 0.06, 5.0, at + Vector3(0.0, 2.7, 0.0), _standard(Color("#4a4258"), 0.5, 0.5), Vector3.ZERO, null, 8)
			mast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var light := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radius = 0.2
			sphere.height = 0.4
			light.mesh = sphere
			light.material_override = _glowing(Color("#ff4d5e"), 4.0)
			light.position = at + Vector3(0.0, 5.3, 0.0)
			add_child(light)
		3:
			_box(Vector3(width * 0.6, 1.2, depth * 0.5), at + Vector3(0.0, 0.8, 0.0), _standard(colour.lightened(0.15), 0.8), false)


## Big soft toy clouds, lit pink and orange from below, far behind the city.
func _clouds() -> void:
	var tints := [Color("#ff9db0"), Color("#ffc08a"), Color("#d9a0e0")]
	for i in 9:
		var cloud_material := _glowing(tints[i % tints.size()], 0.9)
		cloud_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var centre := Vector3(rng.randf_range(-90.0, 90.0), rng.randf_range(14.0, 38.0), rng.randf_range(-150.0, -115.0))
		for blob in 5:
			var puff := MeshInstance3D.new()
			var m := SphereMesh.new()
			var r := rng.randf_range(5.0, 11.0)
			m.radius = r
			m.height = r * 1.1
			puff.mesh = m
			puff.material_override = cloud_material
			puff.position = centre + Vector3(rng.randf_range(-12.0, 12.0), rng.randf_range(-1.0, 2.0), rng.randf_range(-3.0, 3.0))
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(puff)


## A bench with a towel and a water bottle, a bucket and a plant: a gym corner to the right of the ring.
func _props() -> void:
	var wood := _standard(Color("#8a5a3a"), 0.7)
	_box(Vector3(1.5, 0.08, 0.45), Vector3(3.9, 0.45, -1.6), wood)
	_box(Vector3(0.08, 0.45, 0.4), Vector3(3.3, 0.225, -1.6), wood)
	_box(Vector3(0.08, 0.45, 0.4), Vector3(4.5, 0.225, -1.6), wood)
	_box(Vector3(0.5, 0.05, 0.38), Vector3(3.7, 0.52, -1.6), _standard(Color("#f4efe4"), 0.9))
	_cylinder(0.045, 0.045, 0.24, Vector3(4.2, 0.62, -1.6), _standard(Color("#3a8fd8"), 0.3, 0.2))
	_cylinder(0.2, 0.17, 0.34, Vector3(-3.5, 0.17, -1.0), _standard(Color("#e8e0d0"), 0.5, 0.5))


## Dust motes that drift in the sunset light.
func _motes() -> void:
	var count := 520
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
		var size := rng.randf_range(0.014, 0.034)
		var at := Vector3(rng.randf_range(-3.2, 3.2), rng.randf_range(0.2, 2.6), rng.randf_range(-2.6, 2.6))
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(size, size, size)), at))
		multimesh.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, rng.randf()))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.extra_cull_margin = 100.0
	add_child(instance)
