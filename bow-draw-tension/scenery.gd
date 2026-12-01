class_name Scenery
extends Node3D
## A summer-camp archery range by a lake: a mown lawn, a painted target on an easel in front of a stack of hay bales, a few
## more targets down the line, canoes pulled up on the sand, a short pier, a grove of pines, bunting on two poles, and the
## far shore across the water in a blue haze. Built from code with a seeded random generator, so it is the same range every
## run. The water, the wind in the bunting and the drifting pollen keep moving while the game is held (this node never pauses).
##
## The range is laid out along the x axis: the archer stands at the origin and shoots toward +x. The lawn ends at the shore
## (x = SHORE_X on the target side, z = SHORE_Z behind the targets), and the lake runs on from there.

const SEED := 20261201
const SKY_SHADER := preload("res://sky.gdshader")
const GRASS_SHADER := preload("res://grass.gdshader")
const WOOD_SHADER := preload("res://wood.gdshader")
const HEDGE_SHADER := preload("res://hedge.gdshader")
const STRAW_SHADER := preload("res://straw.gdshader")
const TARGET_SHADER := preload("res://target_face.gdshader")
const WATER_SHADER := preload("res://water.gdshader")
const PINE_SHADER := preload("res://pine.gdshader")
const MOTE_SHADER := preload("res://motes.gdshader")

## Where the lawn ends and the lake begins.
const SHORE_X := 8.2
const SHORE_Z := -3.4
const WATER_Y := -0.12
## The target on its easel: the plane its painted face lies in, how high its middle is, and the radius of its last painted ring.
const TARGET_X := 4.58
const TARGET_Y := 1.0
const TARGET_RADIUS := 0.56
## The radius the target shader measures its rings over (target_face.gdshader).
const TARGET_RING_RADIUS := 0.5
const TARGET_DEPTH := 0.14
## The hay bales behind it: where the stack's front face is, and the bale's size (long side along z).
const BALE_X := 4.74
const BALE_SIZE := Vector3(0.46, 0.46, 0.9)
## The bale stack's half width along z, which is where the nervous plush stands just past.
const STACK_HALF_Z := 0.91
## Where the peeker's hay-bale wall stands, on the camera's side of the lane.
const PEEK_WALL_X := 4.8
const PEEK_WALL_Z := 1.67

var rng := RandomNumberGenerator.new()
var clock := 0.0
var flags: Array[MeshInstance3D] = []
var sun: DirectionalLight3D
var target_body: StaticBody3D


func build() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.seed = SEED
	_environment()
	_lights()
	_lawn()
	_lake()
	_far_shore()
	_pines()
	_hero_target()
	_other_targets()
	_peek_wall()
	_camp()
	_canoes()
	_pier()
	_bunting()
	_reeds_and_rocks()
	_motes()


func _process(delta: float) -> void:
	clock += delta
	# The bunting ripples in a breeze that never stops, whatever the game is doing.
	for i in flags.size():
		var f := flags[i]
		f.rotation.x = deg_to_rad(sin(clock * 2.1 + float(i) * 0.9) * 9.0)
		f.rotation.z = deg_to_rad(sin(clock * 1.3 + float(i) * 1.7) * 5.0)


# ---------- the sky, the sun and the glow ----------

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
	env.ambient_light_energy = 0.7
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.7
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.3
	env.glow_strength = 1.0
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.3
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	# A light summer haze that thickens with distance, so the far shore falls back into blue.
	env.fog_enabled = true
	env.fog_light_color = Color("#b9dcee")
	env.fog_density = 0.006
	env.fog_sky_affect = 0.25
	env.fog_sun_scatter = 0.2
	env.fog_aerial_perspective = 0.6
	env.ssao_enabled = true
	env.ssao_radius = 0.5
	env.ssao_intensity = 1.1
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.14
	env.adjustment_saturation = 1.28
	var holder := WorldEnvironment.new()
	holder.environment = env
	add_child(holder)


## The sun is the key, warm and high on the camera's side of the archer, so its face is lit. A bright rim comes from the lake
## side behind the target, and a pale blue fill from the left keeps the shadow side of the plushes, the bales and the canoes
## readable, so no shadow hides a face.
func _lights() -> void:
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.92, 0.78)
	sun.light_energy = 2.1
	sun.light_specular = 1.0
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 16.0
	sun.light_angular_distance = 1.0
	add_child(sun)
	sun.look_at_from_position(Vector3.ZERO, Vector3(0.55, -0.8, -0.35), Vector3.UP)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(1.0, 0.88, 0.6)
	rim.light_energy = 1.0
	rim.shadow_enabled = false
	add_child(rim)
	rim.look_at_from_position(Vector3.ZERO, Vector3(-0.6, -0.3, 0.7), Vector3.UP)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.72, 0.84, 1.0)
	fill.light_energy = 0.75
	fill.shadow_enabled = false
	add_child(fill)
	fill.look_at_from_position(Vector3.ZERO, Vector3(0.25, -0.35, -0.9), Vector3.UP)


# ---------- helpers ----------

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


func _straw() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = STRAW_SHADER
	return m


## One hay bale at `at` (its middle), turned about the vertical by `yaw` degrees, a little off true so a stack looks stacked
## by hand.
func _bale(at: Vector3, yaw: float, material: Material, parent: Node3D = null) -> MeshInstance3D:
	var m := _box(BALE_SIZE, at, material, Vector3(0.0, yaw, 0.0), parent)
	return m


# ---------- the lawn, the lake and the far shore ----------

func _lawn() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = GRASS_SHADER
	var plane := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	var x0 := -22.0
	var z1 := 22.0
	mesh.size = Vector2(SHORE_X - x0, z1 - SHORE_Z)
	plane.mesh = mesh
	plane.position = Vector3((SHORE_X + x0) * 0.5, 0.0, (SHORE_Z + z1) * 0.5)
	plane.material_override = mat
	add_child(plane)
	# The bank: the lawn's edge drops to the sand, a thin dark lip of soil, so the grass does not end in a knife edge.
	var soil := _standard(Color("#5a4026"), 0.95)
	_box(Vector3(0.14, 0.14, z1 - SHORE_Z), Vector3(SHORE_X - 0.02, -0.06, (SHORE_Z + z1) * 0.5), soil, Vector3.ZERO, null, false)
	_box(Vector3(SHORE_X - x0, 0.14, 0.14), Vector3((SHORE_X + x0) * 0.5, -0.06, SHORE_Z + 0.02), soil, Vector3.ZERO, null, false)
	# A worn dirt path from the camp to the shooting line.
	var path := _standard(Color("#b79a68"), 0.98)
	for i in 7:
		var disc := _cylinder(0.5, 0.52, 0.012, Vector3(-3.2 + float(i) * 0.9, 0.006, 0.55 + rng.randf_range(-0.12, 0.12)), path, Vector3.ZERO, null, 24)
		disc.scale = Vector3(1.0, 1.0, 0.7)
	# The shooting line: a strip of pale gravel under the archer's feet.
	var gravel := _cylinder(0.7, 0.72, 0.014, Vector3(0.0, 0.007, 0.0), path, Vector3.ZERO, null, 28)
	gravel.scale = Vector3(1.0, 1.0, 0.8)


func _lake() -> void:
	# Sand under the shallows: a plane that slopes down from the lip into the water on both shores.
	var sand := _standard(Color("#d8c38f"), 0.95)
	var slope_x := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(5.0, 40.0)
	slope_x.mesh = plane
	slope_x.material_override = sand
	slope_x.rotation_degrees = Vector3(0.0, 0.0, 8.0)
	slope_x.position = Vector3(SHORE_X + 2.45, -0.14, 6.0)
	add_child(slope_x)
	var slope_z := MeshInstance3D.new()
	var plane_z := PlaneMesh.new()
	plane_z.size = Vector2(60.0, 5.0)
	slope_z.mesh = plane_z
	slope_z.material_override = sand
	slope_z.rotation_degrees = Vector3(-8.0, 0.0, 0.0)
	slope_z.position = Vector3(-8.0, -0.14, SHORE_Z - 2.45)
	add_child(slope_z)
	var water := MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(600.0, 600.0)
	water.mesh = sheet
	var mat := ShaderMaterial.new()
	mat.shader = WATER_SHADER
	water.material_override = mat
	water.position = Vector3(0.0, WATER_Y, 0.0)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)


## The pine tree mesh: stacked tiers over a short trunk, one unit tall. The pine shader reads the height to find the trunk.
func _pine_mesh() -> ArrayMesh:
	var profile := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.018, 0.0), Vector2(0.018, 0.16),
		Vector2(0.17, 0.16), Vector2(0.06, 0.34),
		Vector2(0.14, 0.34), Vector2(0.05, 0.52),
		Vector2(0.115, 0.52), Vector2(0.04, 0.7),
		Vector2(0.085, 0.7), Vector2(0.0, 1.0),
	])
	return Lathe.mesh(profile, 14, true)


func _planted_pines(spots: Array[Vector3], heights: Array[float], material: Material) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	multi.mesh = _pine_mesh()
	multi.instance_count = spots.size()
	for i in spots.size():
		var h := heights[i]
		var turn := rng.randf() * TAU
		var basis := Basis.from_euler(Vector3(0.0, turn, 0.0)).scaled(Vector3(h * 0.5, h, h * 0.5))
		multi.set_instance_transform(i, Transform3D(basis, spots[i]))
		multi.set_instance_custom_data(i, Color(rng.randf(), 0.0, 0.0, 0.0))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	instance.material_override = material
	add_child(instance)


func _far_shore() -> void:
	var hill := ShaderMaterial.new()
	hill.shader = HEDGE_SHADER
	hill.set_shader_parameter(&"base", Color(0.1, 0.3, 0.2))
	hill.set_shader_parameter(&"light", Color(0.22, 0.46, 0.28))
	# Two rows of rounded wooded hills across the water, one behind the other, so the haze separates them.
	for row in 2:
		for i in 12:
			var along := -90.0 + float(i) * 18.0 + rng.randf_range(-4.0, 4.0) + float(row) * 9.0
			var r := rng.randf_range(16.0, 26.0) * (1.0 + 0.4 * float(row))
			var hill_a := _sphere(r, Vector3(along, -r * 0.62 + 2.0 * float(row), -70.0 - 40.0 * float(row)), hill, 1.0)
			hill_a.scale = Vector3(1.3, 0.55, 1.0)
			hill_a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var hill_b := _sphere(r, Vector3(95.0 + 40.0 * float(row), -r * 0.62 + 2.0 * float(row), along - 30.0), hill, 1.0)
			hill_b.scale = Vector3(1.0, 0.55, 1.3)
			hill_b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shoreline across the water, planted with pines.
	var far := ShaderMaterial.new()
	far.shader = PINE_SHADER
	var spots: Array[Vector3] = []
	var heights: Array[float] = []
	for i in 150:
		spots.append(Vector3(-110.0 + float(i) * 1.5 + rng.randf_range(-0.6, 0.6), 0.5, -62.0 - rng.randf_range(0.0, 7.0)))
		heights.append(rng.randf_range(7.0, 12.0))
	for i in 90:
		spots.append(Vector3(66.0 + rng.randf_range(0.0, 8.0), 0.5, -62.0 + float(i) * 1.7 + rng.randf_range(-0.6, 0.6)))
		heights.append(rng.randf_range(7.0, 12.0))
	_planted_pines(spots, heights, far)
	# The strip of bank under those pines: a long low mound of grass, so the trunks have a shore to stand on.
	var bank := ShaderMaterial.new()
	bank.shader = GRASS_SHADER
	var bank_a := _box(Vector3(260.0, 2.0, 14.0), Vector3(0.0, -0.5, -64.0), bank, Vector3.ZERO, null, false)
	bank_a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bank_b := _box(Vector3(14.0, 2.0, 170.0), Vector3(70.0, -0.5, -10.0), bank, Vector3.ZERO, null, false)
	bank_b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _pines() -> void:
	# The near grove: a few tall pines at the back of the camp (behind the archer's left shoulder as the camera sees it) and
	# two down the line past the canoes.
	var mat := ShaderMaterial.new()
	mat.shader = PINE_SHADER
	var spots: Array[Vector3] = []
	var heights: Array[float] = []
	var trees := [
		Vector3(-6.5, 0.0, -2.2), Vector3(-9.5, 0.0, -0.6), Vector3(-8.0, 0.0, 3.8), Vector3(-12.0, 0.0, 2.0),
		Vector3(-5.0, 0.0, -2.9), Vector3(-13.5, 0.0, 6.5), Vector3(-10.5, 0.0, 9.5), Vector3(-6.0, 0.0, 12.0),
		Vector3(3.0, 0.0, -2.8), Vector3(6.2, 0.0, -2.9), Vector3(7.4, 0.0, 9.5), Vector3(2.0, 0.0, 12.5),
		Vector3(-1.5, 0.0, 14.0), Vector3(-3.5, 0.0, -2.9), Vector3(1.0, 0.0, -3.1),
	]
	for spot: Vector3 in trees:
		spots.append(spot)
		heights.append(rng.randf_range(5.2, 8.5))
	_planted_pines(spots, heights, mat)


# ---------- the targets ----------

func _target_face(radius: float) -> MeshInstance3D:
	var face := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = TARGET_DEPTH
	disc.radial_segments = 64
	disc.rings = 1
	face.mesh = disc
	var mat := ShaderMaterial.new()
	mat.shader = TARGET_SHADER
	face.material_override = mat
	# The shader's rings are measured over a radius of 0.5, so the mesh is scaled to put the last ring at the target's radius. The
	# mesh itself is built at that radius too, so the face reaches past the last ring and its straw boss shows as a border.
	face.scale = Vector3(radius / TARGET_RING_RADIUS, 1.0, radius / TARGET_RING_RADIUS)
	return face


## The radius of the whole face of a target whose last painted ring is at `radius`: the mesh is built at `radius` and then scaled.
static func target_face_radius(radius: float) -> float:
	return radius * radius / TARGET_RING_RADIUS


## A painted target on a wooden easel: a straw boss with rings of paint, standing on two long legs and a short back one.
func _easel(at: Vector3, radius: float, body_parent: Node3D = null) -> Node3D:
	var easel := Node3D.new()
	easel.position = at
	add_child(easel)
	var wood := _wood(Color(0.55, 0.38, 0.2), 0.14, 0.45)
	var face := _target_face(radius)
	# The cylinder's axis is y; the face looks toward -x (toward the archer).
	face.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	face.position = Vector3(0.0, TARGET_Y, 0.0)
	easel.add_child(face)
	var leg_h := TARGET_Y + radius + 0.12
	for z in [-0.34, 0.34]:
		_box(Vector3(0.07, leg_h, 0.07), Vector3(TARGET_DEPTH * 0.5 + 0.1, leg_h * 0.5, z), wood, Vector3(0.0, 0.0, -4.0), easel)
	_box(Vector3(0.07, leg_h * 0.9, 0.07), Vector3(TARGET_DEPTH * 0.5 + 0.45, leg_h * 0.45, 0.0), wood, Vector3(0.0, 0.0, 22.0), easel)
	# The cross bar the boss rests on, and a strap round it.
	_box(Vector3(0.05, 0.05, 0.95), Vector3(TARGET_DEPTH * 0.5 + 0.06, TARGET_Y - radius * 0.7, 0.0), wood, Vector3.ZERO, easel)
	return easel


func _hero_target() -> void:
	var at := Vector3(TARGET_X + TARGET_DEPTH * 0.5, 0.0, 0.0)
	_easel(at, TARGET_RADIUS)
	# The collider the arrows stick to: the whole face, rings and straw border, a flat disc just thicker than the paint.
	target_body = StaticBody3D.new()
	target_body.name = "TargetFace"
	target_body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = target_face_radius(TARGET_RADIUS)
	cylinder.height = TARGET_DEPTH
	shape.shape = cylinder
	shape.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	target_body.add_child(shape)
	target_body.position = Vector3(TARGET_X + TARGET_DEPTH * 0.5, TARGET_Y, 0.0)
	add_child(target_body)
	# The bales behind it: a backstop of two under one, bound with string, a little off square.
	var straw := _straw()
	var base_x := BALE_X + BALE_SIZE.x * 0.5
	for z in [-0.46, 0.46]:
		_bale(Vector3(base_x, BALE_SIZE.y * 0.5, z), rng.randf_range(-1.5, 1.5), straw)
	_bale(Vector3(base_x + rng.randf_range(-0.01, 0.01), BALE_SIZE.y * 1.5, 0.0), rng.randf_range(-1.5, 1.5), straw)
	# The backstop's collider, so a stray arrow sticks in the hay.
	var hay := StaticBody3D.new()
	hay.collision_layer = 1
	var hay_shape := CollisionShape3D.new()
	var hay_box := BoxShape3D.new()
	hay_box.size = Vector3(BALE_SIZE.x, BALE_SIZE.y * 2.0, STACK_HALF_Z * 2.0)
	hay_shape.shape = hay_box
	hay.add_child(hay_shape)
	hay.position = Vector3(base_x, BALE_SIZE.y, 0.0)
	add_child(hay)
	# The ground, as a collider, so an arrow that falls short sticks in the lawn.
	var ground := StaticBody3D.new()
	ground.collision_layer = 1
	var ground_shape := CollisionShape3D.new()
	var ground_box := BoxShape3D.new()
	ground_box.size = Vector3(60.0, 1.0, 60.0)
	ground_shape.shape = ground_box
	ground.add_child(ground_shape)
	ground.position = Vector3(0.0, -0.5, 0.0)
	add_child(ground)


## A low hay-bale wall on the camera's side of the lane, for the peeker to hide behind: two bales laid end to end.
func _peek_wall() -> void:
	var straw := _straw()
	for dx in [-0.46, 0.46]:
		_bale(Vector3(PEEK_WALL_X + dx, BALE_SIZE.y * 0.5, PEEK_WALL_Z), 90.0 + rng.randf_range(-1.5, 1.5), straw)


func _other_targets() -> void:
	# Three more targets down the line, further back and a little smaller in the eye: a stack of bales as a backstop each, on
	# the far side of the lawn from the camera, so the line reads as a range with depth.
	var straw := _straw()
	var spots := [Vector3(5.4, 0.0, -2.0), Vector3(4.0, 0.0, -3.0), Vector3(6.6, 0.0, 1.9)]
	for i in spots.size():
		var spot: Vector3 = spots[i]
		var easel := _easel(spot, 0.5)
		easel.rotation_degrees.y = float(i) * 6.0 - 6.0
		var stack := Node3D.new()
		stack.position = spot + Vector3(0.62, 0.0, 0.0)
		stack.rotation_degrees.y = float(i) * 6.0 - 6.0
		add_child(stack)
		for z in [-0.46, 0.46]:
			_bale(Vector3(0.0, BALE_SIZE.y * 0.5, z), rng.randf_range(-2.0, 2.0), straw, stack)
		_bale(Vector3(0.0, BALE_SIZE.y * 1.5, 0.0), rng.randf_range(-2.0, 2.0), straw, stack)


# ---------- the camp ----------

func _camp() -> void:
	var wood := _wood(Color(0.6, 0.42, 0.24), 0.16, 0.4)
	# A bench and a rack of spare bows behind the shooting line (on the far side from the camera, so they stay behind the archer).
	_box(Vector3(1.5, 0.06, 0.3), Vector3(-1.2, 0.46, -1.6), wood)
	for x in [-1.8, -0.6]:
		_box(Vector3(0.07, 0.46, 0.26), Vector3(x, 0.23, -1.6), wood)
	# A bucket of foam arrows beside it.
	var bucket := _standard(Color("#d2492f"), 0.5)
	_cylinder(0.17, 0.13, 0.34, Vector3(-2.3, 0.17, -1.4), bucket)
	var shaft := _standard(Color("#e8d6a6"), 0.7)
	var foam := _standard(Color("#ffb347"), 0.6)
	for i in 7:
		var tilt := Vector3(rng.randf_range(-12.0, 12.0), 0.0, rng.randf_range(-12.0, 12.0))
		var at := Vector3(-2.3 + rng.randf_range(-0.07, 0.07), 0.62, -1.4 + rng.randf_range(-0.07, 0.07))
		_cylinder(0.008, 0.008, 0.62, at, shaft, tilt)
		_sphere(0.022, at + Vector3(0.0, 0.31, 0.0), foam)
	# A little wooden sign on a post: a painted target, no words.
	var post := _wood(Color(0.5, 0.34, 0.18), 0.2, 0.4)
	_box(Vector3(0.1, 1.5, 0.1), Vector3(-4.2, 0.75, -2.3), post)
	var board := _box(Vector3(0.9, 0.5, 0.06), Vector3(-4.2, 1.36, -2.3), _wood(Color(0.94, 0.88, 0.7), 0.5, 0.2), Vector3(0.0, 8.0, 0.0))
	var dot := _cylinder(0.17, 0.17, 0.02, Vector3(0.0, 0.0, 0.04), _standard(Color("#d6392d"), 0.6), Vector3(90.0, 0.0, 0.0), board, 28)
	dot.scale = Vector3(1.0, 1.0, 1.0)
	# Stones along the edge of the path to the line.
	var stone := _standard(Color("#b9b4a6"), 0.9)
	for i in 6:
		_sphere(0.1, Vector3(-3.6 + float(i) * 0.95, 0.04, 1.25 + rng.randf_range(-0.05, 0.05)), stone, 0.6)


func _bunting() -> void:
	# Two poles along the back of the lawn with a line of small triangular flags strung between them, in the camp's colours.
	var pole := _wood(Color(0.62, 0.45, 0.28), 0.3, 0.3)
	var a := Vector3(1.0, 0.0, -2.6)
	var b := Vector3(7.0, 0.0, -2.6)
	for p in [a, b]:
		_cylinder(0.045, 0.06, 3.2, p + Vector3(0.0, 1.6, 0.0), pole)
	var rope := _standard(Color("#4b3a26"), 0.9)
	var colours := [Color("#ff6b57"), Color("#ffd447"), Color("#4fc2a0"), Color("#5a9cf0"), Color("#ff8fc2")]
	var count := 13
	var prev := a + Vector3(0.0, 3.1, 0.0)
	for i in count:
		var t := float(i + 1) / float(count + 1)
		var sag := sin(t * PI) * 0.45
		var at := a.lerp(b, t) + Vector3(0.0, 3.1 - sag, 0.0)
		var seg := (at - prev)
		var mid := prev + seg * 0.5
		var cord := _cylinder(0.008, 0.008, seg.length(), mid, rope)
		cord.look_at_from_position(mid, at, Vector3.UP)
		cord.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		prev = at
		var flag := MeshInstance3D.new()
		var tri := PrismMesh.new()
		tri.size = Vector3(0.3, 0.38, 0.015)
		tri.left_to_right = 0.5
		flag.mesh = tri
		flag.material_override = _standard(colours[i % colours.size()], 0.8)
		flag.position = at + Vector3(0.0, -0.19, 0.0)
		flag.rotation_degrees = Vector3(0.0, 0.0, 180.0)
		add_child(flag)
		flags.append(flag)
	var cord_end := _cylinder(0.008, 0.008, 0.2, b + Vector3(0.0, 3.0, 0.0), rope)
	cord_end.rotation_degrees = Vector3(0.0, 0.0, 90.0)


func _canoes() -> void:
	# Two canoes pulled up on the sand beside the lawn's lake edge, one red and one teal, upside-down-free and tipped a little
	# toward the water, with a paddle across each.
	var colours := [Color("#d9402e"), Color("#1f9d9a")]
	var spots := [Vector3(8.3, -0.02, 2.7), Vector3(8.5, -0.04, 4.6)]
	for i in 2:
		var canoe := Node3D.new()
		canoe.position = spots[i]
		canoe.rotation_degrees = Vector3(0.0, 82.0 + float(i) * 9.0, 0.0)
		add_child(canoe)
		var hull := MeshInstance3D.new()
		hull.mesh = _canoe_mesh(1.0)
		var mat := _standard(colours[i], 0.35)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		hull.material_override = mat
		canoe.add_child(hull)
		# Two thwarts across it and a paddle laid over them.
		var wood := _wood(Color(0.7, 0.5, 0.3), 0.14, 0.4)
		for z in [-0.5, 0.5]:
			_box(Vector3(0.36, 0.035, 0.07), Vector3(0.0, 0.32, z), wood, Vector3.ZERO, canoe)
		var paddle := _box(Vector3(0.05, 0.03, 1.2), Vector3(0.0, 0.36, 0.0), wood, Vector3(0.0, 24.0, 0.0), canoe)
		_box(Vector3(0.14, 0.025, 0.3), Vector3(0.0, 0.0, 0.55), wood, Vector3.ZERO, paddle)


## A canoe hull one unit across the long way... 2.6 m long, 0.8 m wide, with pointed ends that sweep up, built from cross
## sections of a half ellipse. Its long axis is z.
func _canoe_mesh(scale_factor: float) -> ArrayMesh:
	var length := 2.6 * scale_factor
	var half_width := 0.4 * scale_factor
	var depth := 0.34 * scale_factor
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 22
	var around := 14
	var grid: Array = []
	for i in rings + 1:
		var u := float(i) / float(rings)
		var z := (u - 0.5) * length
		# The beam swells in the middle and pinches to a point; the ends sweep up.
		var beam := pow(sin(u * PI), 0.62)
		var lift := pow(absf(u * 2.0 - 1.0), 3.0) * 0.28 * scale_factor
		var row: Array = []
		for k in around + 1:
			var a := PI * float(k) / float(around)
			var x := cos(a) * half_width * beam
			var y := depth - sin(a) * depth * beam + lift
			row.append(Vector3(x, y, z))
		grid.append(row)
	for i in rings:
		for k in around:
			var a: Vector3 = grid[i][k]
			var b: Vector3 = grid[i + 1][k]
			var c: Vector3 = grid[i + 1][k + 1]
			var d: Vector3 = grid[i][k + 1]
			for tri in [[a, b, c], [a, c, d]]:
				var n: Vector3 = ((tri[1] - tri[0]) as Vector3).cross((tri[2] - tri[0]) as Vector3).normalized()
				for v: Vector3 in tri:
					st.set_normal(n)
					st.add_vertex(v)
	st.generate_normals()
	return st.commit()


func _pier() -> void:
	var wood := _wood(Color(0.58, 0.4, 0.22), 0.16, 0.45)
	var dark := _wood(Color(0.36, 0.24, 0.13), 0.3, 0.5)
	var z := -1.7
	for i in 14:
		_box(Vector3(0.28, 0.05, 1.3), Vector3(SHORE_X + 0.4 + float(i) * 0.3, 0.0, z), wood, Vector3(0.0, rng.randf_range(-0.6, 0.6), 0.0))
	for i in 5:
		var x := SHORE_X + 0.6 + float(i) * 0.95
		for side in [-0.6, 0.6]:
			_cylinder(0.055, 0.06, 1.1, Vector3(x, -0.4, z + side), dark)
	_box(Vector3(4.4, 0.06, 0.07), Vector3(SHORE_X + 2.6, -0.04, z - 0.64), dark)
	_box(Vector3(4.4, 0.06, 0.07), Vector3(SHORE_X + 2.6, -0.04, z + 0.64), dark)


func _reeds_and_rocks() -> void:
	var rock := _standard(Color("#8c8a82"), 0.9)
	for i in 14:
		var along := rng.randf_range(-4.0, 7.5)
		var r := rng.randf_range(0.1, 0.28)
		var m := _sphere(r, Vector3(along, -0.06, SHORE_Z - rng.randf_range(0.0, 0.5)), rock, 0.7)
		m.scale = Vector3(rng.randf_range(0.9, 1.5), 1.0, rng.randf_range(0.9, 1.3))
	for i in 9:
		var along := rng.randf_range(-4.0, 8.0)
		var r := rng.randf_range(0.1, 0.25)
		var m := _sphere(r, Vector3(SHORE_X + rng.randf_range(0.0, 0.5), -0.06, along + 4.0), rock, 0.7)
		m.scale = Vector3(rng.randf_range(0.9, 1.4), 1.0, rng.randf_range(0.9, 1.4))
	# Reeds: clusters of thin leaves standing in the shallows.
	var reed := _standard(Color("#6f9a3a"), 0.7)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.012
	cone.height = 1.0
	cone.radial_segments = 4
	cone.rings = 1
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = cone
	var count := 160
	multi.instance_count = count
	for i in count:
		var spot := Vector3(SHORE_X - 3.0 + rng.randf_range(-1.0, 3.0), 0.0, SHORE_Z)
		if i % 2 == 0:
			spot = Vector3(rng.randf_range(-5.0, 8.5), 0.0, SHORE_Z - rng.randf_range(0.2, 1.4))
		else:
			spot = Vector3(SHORE_X + rng.randf_range(0.1, 1.3), 0.0, rng.randf_range(-3.0, 9.0))
		var h := rng.randf_range(0.6, 1.2)
		var basis := Basis.from_euler(Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, rng.randf_range(-0.2, 0.2))).scaled(Vector3(1.0, h, 1.0))
		multi.set_instance_transform(i, Transform3D(basis, spot + Vector3(0.0, h * 0.5 - 0.1, 0.0)))
	var reeds := MultiMeshInstance3D.new()
	reeds.multimesh = multi
	reeds.material_override = reed
	reeds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(reeds)


func _motes() -> void:
	# Pollen and dust glinting in the sunlight over the lawn.
	var mat := ShaderMaterial.new()
	mat.shader = MOTE_SHADER
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	multi.mesh = quad
	var count := 60
	multi.instance_count = count
	for i in count:
		var size := rng.randf_range(0.012, 0.03)
		var basis := Basis.IDENTITY.scaled(Vector3.ONE * size)
		var at := Vector3(rng.randf_range(-5.0, 8.0), rng.randf_range(0.4, 2.6), rng.randf_range(-3.0, 4.0))
		multi.set_instance_transform(i, Transform3D(basis, at))
		multi.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, rng.randf()))
	var motes := MultiMeshInstance3D.new()
	motes.multimesh = multi
	motes.material_override = mat
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)
