class_name Scenery
extends Node3D
## The jungle-temple court in warm sun: mossy stone, a roof of slabs with gaps that let shafts of light
## down through dusty air, pillars and carved faces along the back wall, vines that sway, a stone totem that
## spits the darts and a slab that catches them. Built from code with a seeded random generator, so it is the same
## court every run. The court runs along X; the plush rolls toward +X, at the totem.

const SEED := 20261130
const STONE_SHADER := preload("res://stone.gdshader")
const VINE_SHADER := preload("res://vine.gdshader")
const SHAFT_SHADER := preload("res://shaft.gdshader")
const MOTE_SHADER := preload("res://motes.gdshader")
const SKY_SHADER := preload("res://sky.gdshader")

## The court's length (X range), and how often a pillar and a roof slab repeat along it.
const X_MIN := -16.0
const X_MAX := 46.0
const SPACING := 3.4
## The back wall and the near edge of the roof.
const WALL_Z := -1.55
const ROOF_NEAR_Z := 2.7
## The stone totem that spits, at the right end of the arena: its X (the face front) and the height of its face.
const TOTEM_X := 1.5
const TOTEM_Z := -0.8
const TOTEM_HEAD_Y := 0.98
## The face looks 90 degrees round to look along the court; it is turned a little further so the camera sees it.
const TOTEM_TURN_DEGREES := 122.0
const ROOF_Y := 2.3
const ROOF_THICK := 0.5
const SLAB_LENGTH := 2.2
## The sun's direction of travel: down, away from the camera.
const SUN_DIRECTION := Vector3(-0.3, -0.82, -0.48)

var rng := RandomNumberGenerator.new()
## The heads that fire, in order along the roof's edge.
var shooters: Array[StoneHead] = []
var carved: Array[StoneHead] = []


func build() -> void:
	rng.seed = SEED
	_environment()
	_lights()
	_floor()
	_back_wall()
	_roof()
	_pillars()
	_heads()
	_vines()
	_shafts()
	_motes()


static func stone_material(a: Color, b: Color, moss: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = STONE_SHADER
	m.set_shader_parameter(&"stone_a", a)
	m.set_shader_parameter(&"stone_b", b)
	m.set_shader_parameter(&"moss_amount", moss)
	return m


func _environment() -> void:
	var sky := Sky.new()
	var sky_material := ShaderMaterial.new()
	sky_material.shader = SKY_SHADER
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.68, 0.6)
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_strength = 1.0
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.fog_enabled = true
	env.fog_light_color = Color(0.9, 0.84, 0.66)
	env.fog_density = 0.012
	env.fog_aerial_perspective = 0.4
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.03
	env.volumetric_fog_albedo = Color(1.0, 0.92, 0.78)
	env.volumetric_fog_emission = Color(0.04, 0.07, 0.03)
	env.volumetric_fog_emission_energy = 0.6
	env.volumetric_fog_length = 36.0
	env.volumetric_fog_anisotropy = 0.55
	env.ssao_enabled = true
	env.ssao_radius = 0.9
	env.ssao_intensity = 1.6
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.05
	env.adjustment_saturation = 1.12
	var holder := WorldEnvironment.new()
	holder.environment = env
	add_child(holder)


## The key: the sun through the roof, warm and strong. The rim: a cool green from behind the plush that
## outlines it against the wall.
func _lights() -> void:
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.88, 0.66)
	key.light_energy = 2.6
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	key.directional_shadow_max_distance = 24.0
	key.light_angular_distance = 0.8
	key.light_volumetric_fog_energy = 2.4
	add_child(key)
	key.look_at_from_position(Vector3.ZERO, SUN_DIRECTION, Vector3.UP)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.6, 1.0, 0.85)
	rim.light_energy = 1.1
	rim.light_specular = 1.2
	rim.light_volumetric_fog_energy = 0.0
	add_child(rim)
	rim.look_at_from_position(Vector3.ZERO, Vector3(0.25, -0.2, 1.0), Vector3.UP)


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


func _floor() -> void:
	var mat := stone_material(Color(0.7, 0.62, 0.48), Color(0.5, 0.45, 0.37), 0.3)
	var width := X_MAX - X_MIN
	var plane := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(width, 8.0)
	plane.mesh = mesh
	plane.position = Vector3((X_MIN + X_MAX) * 0.5, 0.0, WALL_Z + 4.0)
	plane.material_override = mat
	add_child(plane)


func _back_wall() -> void:
	var mat := stone_material(Color(0.6, 0.55, 0.42), Color(0.4, 0.38, 0.32), 0.55)
	mat.set_shader_parameter(&"glyph_low", 1.98)
	mat.set_shader_parameter(&"glyph_high", 2.26)
	var width := X_MAX - X_MIN
	_box(Vector3(width, 7.0, 1.0), Vector3((X_MIN + X_MAX) * 0.5, 3.5, WALL_Z - 0.5), mat)


## Roof slabs with gaps between them: the sun comes down through the gaps.
func _roof() -> void:
	var mat := stone_material(Color(0.56, 0.5, 0.38), Color(0.38, 0.36, 0.3), 0.75)
	var depth := ROOF_NEAR_Z - WALL_Z
	var k := int(ceil(X_MIN / SPACING))
	while k * SPACING <= X_MAX:
		_box(Vector3(SLAB_LENGTH, ROOF_THICK, depth), Vector3(k * SPACING, ROOF_Y + ROOF_THICK * 0.5, WALL_Z + depth * 0.5), mat)
		k += 1


func _pillars() -> void:
	var mat := stone_material(Color(0.64, 0.58, 0.44), Color(0.44, 0.41, 0.34), 0.5)
	var k := int(ceil(X_MIN / SPACING))
	while k * SPACING <= X_MAX:
		var x := k * SPACING + SPACING * 0.5
		var column := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.34
		cyl.bottom_radius = 0.38
		cyl.height = ROOF_Y
		cyl.radial_segments = 20
		column.mesh = cyl
		column.position = Vector3(x, ROOF_Y * 0.5, WALL_Z + 0.2)
		column.material_override = mat
		add_child(column)
		_box(Vector3(0.9, 0.18, 0.9), Vector3(x, 0.09, WALL_Z + 0.2), mat)
		_box(Vector3(0.9, 0.22, 0.9), Vector3(x, ROOF_Y - 0.11, WALL_Z + 0.2), mat)
		k += 1


## Faces carved into the back wall, which watch, and stone totems standing near the camera's side of the path,
## which spit. A totem's face looks across the corridor at the plush, at the plush's own height, so the dart
## is seen leaving its mouth.
func _heads() -> void:
	var k := int(ceil(X_MIN / SPACING))
	while k * SPACING <= X_MAX:
		var x := k * SPACING
		var carving := StoneHead.build(false)
		carving.position = Vector3(x, 1.55, WALL_Z + 0.4)
		carving.rotation_degrees = Vector3(0.0, 180.0, 0.0)
		carving.scale = Vector3.ONE * 0.9
		add_child(carving)
		carved.append(carving)
		k += 1
	var mat := stone_material(Color(0.64, 0.58, 0.44), Color(0.42, 0.4, 0.34), 0.25)
	# The totem at the right end of the arena: a stone block whose face looks along the corridor at the plush.
	var totem := Node3D.new()
	totem.position = Vector3(TOTEM_X, 0.0, TOTEM_Z)
	add_child(totem)
	var base := _box(Vector3(0.9, 1.0, 1.1), Vector3.ZERO, mat)
	base.reparent(totem, false)
	base.position = Vector3(0.45, 0.5, 0.0)
	var head := StoneHead.build(true)
	head.rotation_degrees = Vector3(0.0, TOTEM_TURN_DEGREES, 0.0)
	head.position = Vector3(0.0, TOTEM_HEAD_Y, 0.0)
	head.scale = Vector3.ONE * 1.15
	head.rest_position = head.position
	totem.add_child(head)
	shooters.append(head)
	# The slab behind the plush, where a dart that misses sticks.
	var slab := _box(Vector3(0.5, 2.0, 1.8), Vector3(Dart.STOP_X - 0.25, 1.0, 0.0), mat)
	slab.name = "Slab"


func _vines() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = VINE_SHADER
	var k := int(ceil(X_MIN / SPACING))
	while k * SPACING <= X_MAX:
		var base := k * SPACING
		for i in 3:
			var x := base + rng.randf_range(-1.6, 1.6)
			_vine(mat, Vector3(x, rng.randf_range(4.2, 5.2), WALL_Z + 0.04), rng.randf_range(2.4, 3.4), 0.34)
		# A few hang from the roof's near edge, short enough to stay above the plush's sightline.
		var near_x := base + rng.randf_range(-1.0, 1.0)
		_vine(mat, Vector3(near_x, ROOF_Y, ROOF_NEAR_Z + 0.03), rng.randf_range(0.5, 0.8), 0.3)
		k += 1


func _vine(mat: ShaderMaterial, top: Vector3, length: float, width: float) -> void:
	var strip := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(width, length)
	quad.subdivide_depth = 6
	strip.mesh = quad
	strip.material_override = mat
	strip.position = top + Vector3(0.0, -length * 0.5, 0.0)
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The quad's UV runs top to bottom, so the shader's `hang` is 0 at the pin and 1 at the tip.
	add_child(strip)


## A slanting sheet of light below each gap in the roof, along the sun's direction.
func _shafts() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = SHAFT_SHADER
	var dir := SUN_DIRECTION.normalized()
	var length := ROOF_Y / absf(dir.y)
	var k := int(ceil(X_MIN / SPACING))
	while k * SPACING <= X_MAX:
		var gap_x := k * SPACING + SPACING * 0.5
		var quad := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(SPACING - SLAB_LENGTH, length)
		quad.mesh = q
		quad.material_override = mat
		var up := -dir
		var out := Vector3(0.0, 0.0, 1.0)
		var xb := up.cross(out).normalized()
		var zb := xb.cross(up).normalized()
		quad.basis = Basis(xb, up, zb)
		quad.position = Vector3(gap_x, ROOF_Y, 0.4) + dir * length * 0.5
		quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(quad)
		k += 1


## Motes of dust that drift in the air.
func _motes() -> void:
	var count := 700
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
		var size := rng.randf_range(0.018, 0.04)
		var at := Vector3(rng.randf_range(X_MIN, X_MAX), rng.randf_range(0.2, 2.9), rng.randf_range(WALL_Z + 0.3, 3.2))
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(size, size, size)), at))
		multimesh.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, rng.randf()))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.extra_cull_margin = 100.0
	add_child(instance)
