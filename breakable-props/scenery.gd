class_name Scenery
extends Node3D
## The smash room: quilted padding on the walls, rubber mats on the floor, steel shelves of crates and pots
## along the back, warm work lamps on a beam, dust drifting in their light and a SMASH sign. The room runs
## along X; the props to smash stand in a row down the middle of it. Built from code with a seeded random
## generator, so it is the same room every run.

const SEED := 20261130
const PADDED := preload("res://padded.gdshader")
const FLOOR_MAT := preload("res://floor_mat.gdshader")
const MOTE_SHADER := preload("res://motes.gdshader")

## Where the row of props stands: the first slot, the gap between slots and how many there are.
const SLOT_FIRST_X := 1.4
const SLOT_SPACING := 1.6
const SLOT_COUNT := 6
## The room's extent along X, the back wall's Z, and the ceiling's height.
const X_MIN := -6.0
const X_MAX := 17.0
const WALL_Z := -2.3
const CEILING_Y := 3.7
## How far apart the lamps and the shelf units are along the back wall.
const LAMP_SPACING := 3.2
const SHELF_SPACING := 3.2

var rng := RandomNumberGenerator.new()
var floor_body: StaticBody3D


static func slot_x(index: int) -> float:
	return SLOT_FIRST_X + SLOT_SPACING * float(index)


func build() -> void:
	rng.seed = SEED
	_environment()
	_lights()
	_floor()
	_walls()
	_ceiling()
	_shelves()
	_lamps()
	_sign()
	_marks()
	_motes()


func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.025, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.4, 0.62)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_strength = 1.0
	env.glow_bloom = 0.1
	env.glow_hdr_threshold = 1.3
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.02
	env.volumetric_fog_albedo = Color(1.0, 0.9, 0.75)
	env.volumetric_fog_length = 30.0
	env.volumetric_fog_anisotropy = 0.5
	env.ssao_enabled = true
	env.ssao_radius = 0.8
	env.ssao_intensity = 1.8
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.12
	var holder := WorldEnvironment.new()
	holder.environment = env
	add_child(holder)


## The key light is a warm lamp from the front left and above, with shadows. The rim is a cool light from
## behind the plush that outlines it against the wall.
func _lights() -> void:
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.82, 0.6)
	key.light_energy = 2.4
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	key.directional_shadow_max_distance = 14.0
	key.light_angular_distance = 0.6
	key.light_volumetric_fog_energy = 0.0
	add_child(key)
	key.look_at_from_position(Vector3.ZERO, Vector3(0.45, -0.7, -0.55), Vector3.UP)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.55, 0.78, 1.0)
	rim.light_energy = 1.4
	rim.light_specular = 1.2
	rim.light_volumetric_fog_energy = 0.0
	add_child(rim)
	rim.look_at_from_position(Vector3.ZERO, Vector3(-0.5, -0.25, 0.85), Vector3.UP)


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


func _solid(size: Vector3, at: Vector3, group := &"") -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	var surface := PhysicsMaterial.new()
	surface.friction = 1.0
	surface.bounce = 0.1
	body.physics_material_override = surface
	if group != &"":
		body.add_to_group(group)
	add_child(body)
	return body


func _floor() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = FLOOR_MAT
	var width := X_MAX - X_MIN
	var plane := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(width, 9.0)
	plane.mesh = mesh
	plane.position = Vector3((X_MIN + X_MAX) * 0.5, 0.0, WALL_Z + 4.5)
	plane.material_override = mat
	add_child(plane)
	floor_body = _solid(Vector3(width, 1.0, 9.0), Vector3((X_MIN + X_MAX) * 0.5, -0.5, WALL_Z + 4.5), &"floor")
	floor_body.name = "Floor"


func _walls() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = PADDED
	var width := X_MAX - X_MIN
	_box(Vector3(width, CEILING_Y, 0.5), Vector3((X_MIN + X_MAX) * 0.5, CEILING_Y * 0.5, WALL_Z - 0.25), mat)
	_solid(Vector3(width, CEILING_Y, 1.0), Vector3((X_MIN + X_MAX) * 0.5, CEILING_Y * 0.5, WALL_Z - 0.5))
	# A low padded rail along the foot of the back wall, so thrown pieces do not slide under the padding.
	var rail := StandardMaterial3D.new()
	rail.albedo_color = Color(0.12, 0.12, 0.15)
	rail.roughness = 0.5
	_box(Vector3(width, 0.22, 0.22), Vector3((X_MIN + X_MAX) * 0.5, 0.11, WALL_Z + 0.11), rail)
	# The room's two ends are walls too, so nothing leaves it.
	_solid(Vector3(1.0, CEILING_Y, 9.0), Vector3(X_MIN - 0.5, CEILING_Y * 0.5, WALL_Z + 4.5))
	_solid(Vector3(1.0, CEILING_Y, 9.0), Vector3(X_MAX + 0.5, CEILING_Y * 0.5, WALL_Z + 4.5))
	_box(Vector3(0.4, CEILING_Y, 9.0), Vector3(X_MIN - 0.2, CEILING_Y * 0.5, WALL_Z + 4.5), mat)


func _ceiling() -> void:
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.08, 0.07, 0.1)
	dark.roughness = 0.9
	var width := X_MAX - X_MIN
	_box(Vector3(width, 0.3, 9.0), Vector3((X_MIN + X_MAX) * 0.5, CEILING_Y + 0.15, WALL_Z + 4.5), dark, false)
	var beam := StandardMaterial3D.new()
	beam.albedo_color = Color(0.17, 0.17, 0.2)
	beam.metallic = 0.6
	beam.roughness = 0.4
	_box(Vector3(width, 0.18, 0.3), Vector3((X_MIN + X_MAX) * 0.5, CEILING_Y - 0.09, WALL_Z + 2.1), beam)


## Steel shelving along the back wall, a few shelves high, with crates and pots standing on the boards.
func _shelves() -> void:
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.5, 0.54, 0.6)
	steel.metallic = 0.7
	steel.roughness = 0.4
	var board := StandardMaterial3D.new()
	board.albedo_color = Color(0.28, 0.2, 0.15)
	board.roughness = 0.7
	var k := int(ceil(X_MIN / SHELF_SPACING))
	while float(k) * SHELF_SPACING < X_MAX - 1.0:
		var x := float(k) * SHELF_SPACING + 1.0
		var depth := 0.55
		var z := WALL_Z + depth * 0.5 + 0.05
		var width := 2.2
		for post_x in [-1.0, 1.0]:
			_box(Vector3(0.06, 2.6, depth), Vector3(x + post_x * width * 0.5, 1.3, z), steel)
		for level in 3:
			var y := 0.42 + float(level) * 0.82
			_box(Vector3(width, 0.05, depth), Vector3(x, y, z), board)
			_stock(x, y + 0.025, z, width, level)
		k += 1


## What stands on one shelf board: a run of crates and pots.
func _stock(x: float, y: float, z: float, width: float, level: int) -> void:
	var at := x - width * 0.5 + 0.35
	var index := 0
	while at < x + width * 0.5 - 0.3:
		var crate := (index + level) % 2 == 0
		var prop := Prop.new(Breakables.Kind.CRATE if crate else Breakables.Kind.POT, rng.randf() * 10.0)
		var scale_up := rng.randf_range(0.62, 0.78) if crate else rng.randf_range(0.7, 0.9)
		prop.scale = Vector3.ONE * scale_up
		prop.position = Vector3(at, y, z + rng.randf_range(-0.04, 0.04))
		prop.rotation.y = rng.randf_range(-0.4, 0.4)
		prop.decorate()
		add_child(prop)
		at += (0.5 if crate else 0.42) * 1.0 + rng.randf_range(0.0, 0.08)
		index += 1


## A wide work lamp on the beam above each stretch of wall: a cage shade, a bulb and a warm spot of light.
func _lamps() -> void:
	var shade := StandardMaterial3D.new()
	shade.albedo_color = Color(0.9, 0.62, 0.12)
	shade.metallic = 0.4
	shade.roughness = 0.35
	var bulb := StandardMaterial3D.new()
	bulb.albedo_color = Color(1.0, 0.95, 0.8)
	bulb.emission_enabled = true
	bulb.emission = Color(1.0, 0.85, 0.6)
	bulb.emission_energy_multiplier = 5.0
	var k := int(ceil(X_MIN / LAMP_SPACING))
	while float(k) * LAMP_SPACING < X_MAX:
		var x := float(k) * LAMP_SPACING + 0.4
		var y := CEILING_Y - 0.6
		var z := WALL_Z + 2.1
		var cord := _box(Vector3(0.02, 0.5, 0.02), Vector3(x, CEILING_Y - 0.3, z), shade, false)
		cord.name = "Cord"
		var cone := MeshInstance3D.new()
		var cone_mesh := CylinderMesh.new()
		cone_mesh.top_radius = 0.07
		cone_mesh.bottom_radius = 0.3
		cone_mesh.height = 0.28
		cone.mesh = cone_mesh
		cone.material_override = shade
		cone.position = Vector3(x, y, z)
		add_child(cone)
		var glow := MeshInstance3D.new()
		var glow_mesh := SphereMesh.new()
		glow_mesh.radius = 0.1
		glow_mesh.height = 0.2
		glow.mesh = glow_mesh
		glow.material_override = bulb
		glow.position = Vector3(x, y - 0.12, z)
		add_child(glow)
		var spot := SpotLight3D.new()
		spot.light_color = Color(1.0, 0.8, 0.52)
		spot.light_energy = 3.2
		spot.spot_range = 5.5
		spot.spot_angle = 42.0
		spot.spot_attenuation = 0.8
		spot.light_volumetric_fog_energy = 1.6
		spot.position = Vector3(x, y - 0.1, z)
		spot.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		add_child(spot)
		k += 1


## A SMASH sign on the wall: a dark board, a ring of bulbs and big glowing letters.
func _sign() -> void:
	var board := StandardMaterial3D.new()
	board.albedo_color = Color(0.06, 0.05, 0.08)
	board.roughness = 0.5
	var bulb := StandardMaterial3D.new()
	bulb.albedo_color = Color(1.0, 0.9, 0.6)
	bulb.emission_enabled = true
	bulb.emission = Color(1.0, 0.8, 0.45)
	bulb.emission_energy_multiplier = 3.5
	var k := int(ceil(X_MIN / (SHELF_SPACING * 2.0)))
	while float(k) * SHELF_SPACING * 2.0 < X_MAX - 2.0:
		var x := float(k) * SHELF_SPACING * 2.0 + 2.6
		var y := 3.0
		_box(Vector3(2.5, 0.78, 0.08), Vector3(x, y, WALL_Z + 0.06), board)
		for i in 12:
			var f := (float(i) + 0.5) / 12.0
			for edge in [-0.34, 0.34]:
				var b := MeshInstance3D.new()
				var m := SphereMesh.new()
				m.radius = 0.03
				m.height = 0.06
				b.mesh = m
				b.material_override = bulb
				b.position = Vector3(x + (f - 0.5) * 2.36, y + edge, WALL_Z + 0.13)
				add_child(b)
		var label := Label3D.new()
		label.text = "SMASH"
		label.font_size = 190
		label.pixel_size = 0.0043
		label.outline_size = 22
		label.outline_modulate = Color(0.45, 0.04, 0.02)
		label.modulate = Color(2.6, 0.62, 0.22)
		label.shaded = false
		label.double_sided = false
		label.position = Vector3(x, y, WALL_Z + 0.115)
		add_child(label)
		k += 1


## Tape on the floor where each prop stands: four yellow corners.
func _marks() -> void:
	var tape := StandardMaterial3D.new()
	tape.albedo_color = Color(0.95, 0.75, 0.12)
	tape.roughness = 0.6
	for i in SLOT_COUNT:
		var x := slot_x(i)
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				_box(Vector3(0.14, 0.004, 0.022), Vector3(x + sx * 0.31, 0.002, sz * 0.38), tape, false)
				_box(Vector3(0.022, 0.004, 0.14), Vector3(x + sx * 0.38, 0.002, sz * 0.31), tape, false)


## Motes of dust that drift in the lamps' light.
func _motes() -> void:
	var count := 650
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
		var size := rng.randf_range(0.016, 0.036)
		var at := Vector3(rng.randf_range(X_MIN, X_MAX), rng.randf_range(0.3, 3.2), rng.randf_range(WALL_Z + 0.4, 1.8))
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(size, size, size)), at))
		multimesh.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, rng.randf()))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.extra_cull_margin = 100.0
	add_child(instance)
