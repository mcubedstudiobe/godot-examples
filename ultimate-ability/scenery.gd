class_name Scenery
extends Node3D
## A ruined stone circle on a misty moor at dusk: weathered standing stones, heather, low drifting mist, fireflies and a
## purple-orange sky, with distant hills and a lone windswept tree. Built from code with a seeded random generator, so it
## is the same moor every run.
##
## Step two of the lesson lives here too: `dark` (0 to 1) takes the sky, the ambient light and the scene lights down
## together. Setting it is the whole darkening; the caster's own light is not part of this node, so it keeps shining.

const SEED := 20261201
const SKY_SHADER := preload("res://sky.gdshader")
const GROUND_SHADER := preload("res://ground.gdshader")
const STONE_SHADER := preload("res://stone.gdshader")
const MIST_SHADER := preload("res://mist.gdshader")
const GLOW_SHADER := preload("res://glow.gdshader")

## The stone circle: where its middle is, its radius, and how many stones stand in it. The arc nearest the camera is left
## open so no stone ever blocks the view.
const CIRCLE_RADIUS := 4.6
## Heather clumps nearer the camera than this (further along +z) are not shown.
const HEATHER_NEAR_LIMIT := 2.4
const STONE_COUNT := 13
const FIREFLY_COUNT := 64

## Step two: how far each light and the sky fall when `dark` is 1, as a share of its normal energy. The rim light that
## picks the trainees out stays well up, so they are still readable; the sun, the fill, the ambient light and the sky go.
const DARK_SKY := 0.1
const DARK_AMBIENT := 0.14
const DARK_SUN := 0.05
const DARK_FILL := 0.1
const DARK_RIM := 0.6
const DARK_FOG := 0.25
const DARK_TRAINEE_GLOW := 0.5
## The trainees' own light when `dark` is 1: a soft key from the camera's side that only the trainees' render layer receives,
## so their shields, eyes and peeking faces read while the sky and the ground stay dark.
const DARK_TRAINEE_KEY := 1.1

var rng := RandomNumberGenerator.new()
var environment := Environment.new()
var sun := DirectionalLight3D.new()
var rim := DirectionalLight3D.new()
var fill := DirectionalLight3D.new()
var trainee_key := DirectionalLight3D.new()
## The brightness each one has when `dark` is 0.
var base_sky := 1.0
var base_ambient := 0.7
var base_sun := 2.2
var base_rim := 1.5
var base_fill := 0.6
var base_fog := 1.0
var mist_sheets: Array[MeshInstance3D] = []
## 0 is the moor at dusk; 1 is the darkened moor of step two.
var dark := 0.0:
	set(value):
		dark = clampf(value, 0.0, 1.0)
		_apply_dark()
## The materials of the plush trainees, whose unlit fabric glow dims with the moor.
var dimmed: Array[ShaderMaterial] = []


func build() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.seed = SEED
	_environment()
	_lights()
	_ground()
	_stones()
	_heather()
	_hills()
	_tree()
	_mist()
	_fireflies()


func _environment() -> void:
	var sky_material := ShaderMaterial.new()
	sky_material.shader = SKY_SHADER
	var sky := Sky.new()
	sky.sky_material = sky_material
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_sky_contribution = 0.9
	environment.ambient_light_energy = base_ambient
	environment.background_energy_multiplier = base_sky
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = 0.95
	environment.tonemap_white = 6.0
	environment.glow_enabled = true
	environment.glow_intensity = 0.5
	environment.glow_strength = 1.0
	environment.glow_bloom = 0.05
	environment.glow_hdr_threshold = 1.0
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	environment.fog_enabled = true
	environment.fog_light_color = Color("#a0608c")
	environment.fog_light_energy = base_fog
	environment.fog_density = 0.016
	environment.fog_sky_affect = 0.5
	environment.fog_aerial_perspective = 0.4
	environment.ssao_enabled = true
	environment.ssao_radius = 0.6
	environment.ssao_intensity = 1.3
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.1
	environment.adjustment_saturation = 1.2
	var holder := WorldEnvironment.new()
	holder.environment = environment
	add_child(holder)


## The sun has just gone: a warm pink key low on the camera's left lights the faces, an orange rim comes over the
## stones from behind the trainees, and a cool violet fill from the right keeps the shadow side readable.
func _lights() -> void:
	sun.light_color = Color(1.0, 0.7, 0.55)
	sun.light_energy = base_sun
	sun.light_specular = 1.0
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 16.0
	add_child(sun)
	sun.look_at_from_position(Vector3.ZERO, Vector3(0.75, -0.38, -0.5), Vector3.UP)
	rim.light_color = Color(1.0, 0.55, 0.35)
	rim.light_energy = base_rim
	rim.shadow_enabled = false
	add_child(rim)
	rim.look_at_from_position(Vector3.ZERO, Vector3(-0.35, -0.25, 0.9), Vector3.UP)
	fill.light_color = Color(0.55, 0.5, 1.0)
	fill.light_energy = base_fill
	fill.shadow_enabled = false
	add_child(fill)
	fill.look_at_from_position(Vector3.ZERO, Vector3(-0.7, -0.2, -0.4), Vector3.UP)
	trainee_key.light_color = Color(1.0, 0.86, 0.78)
	trainee_key.light_energy = 0.0
	trainee_key.light_specular = 0.3
	trainee_key.shadow_enabled = false
	trainee_key.light_cull_mask = 1 << (Plush.LAYER_TRAINEE - 1)
	add_child(trainee_key)
	trainee_key.look_at_from_position(Vector3.ZERO, Vector3(0.3, -0.35, -0.9), Vector3.UP)


## Step two in one place: every light and the sky go down together as `dark` goes up. The ambient light, the sky and the fog
## ride on the environment; the three scene lights are DirectionalLight3Ds; the trainees' own fabric glow is dimmed too.
func _apply_dark() -> void:
	environment.background_energy_multiplier = lerpf(base_sky, base_sky * DARK_SKY, dark)
	environment.ambient_light_energy = lerpf(base_ambient, base_ambient * DARK_AMBIENT, dark)
	environment.fog_light_energy = lerpf(base_fog, base_fog * DARK_FOG, dark)
	sun.light_energy = lerpf(base_sun, base_sun * DARK_SUN, dark)
	fill.light_energy = lerpf(base_fill, base_fill * DARK_FILL, dark)
	rim.light_energy = lerpf(base_rim, base_rim * DARK_RIM, dark)
	trainee_key.light_energy = DARK_TRAINEE_KEY * dark
	for material in dimmed:
		material.set_shader_parameter(&"fabric_glow", lerpf(1.0, DARK_TRAINEE_GLOW, dark))


func _standard(color: Color, roughness := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m


func _ground() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = GROUND_SHADER
	mat.set_shader_parameter(&"circle_radius", CIRCLE_RADIUS)
	var plane := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(120.0, 100.0)
	plane.mesh = mesh
	plane.position = Vector3(0.0, 0.0, -25.0)
	plane.material_override = mat
	add_child(plane)


## One standing stone: a slab with a rounded top, built by spinning a profile and then stretching it wide and thin.
func _stone_mesh() -> ArrayMesh:
	var profile := PackedVector2Array([
		Vector2(0.0, -0.3), Vector2(0.5, -0.3), Vector2(0.52, 0.0), Vector2(0.5, 0.5), Vector2(0.46, 1.1), Vector2(0.4, 1.7),
		Vector2(0.33, 2.1), Vector2(0.24, 2.35), Vector2(0.12, 2.45), Vector2(0.0, 2.48),
	])
	return Lathe.mesh(profile, 11, true)


func _stones() -> void:
	var mesh := _stone_mesh()
	for i in STONE_COUNT:
		var angle := TAU * float(i) / float(STONE_COUNT) + rng.randf_range(-0.07, 0.07)
		var at := Vector3(sin(angle), 0.0, cos(angle)) * (CIRCLE_RADIUS + rng.randf_range(-0.25, 0.25))
		# The arc facing the camera stays open: a stone there would block the view, so there is none.
		if at.z > 2.2 and absf(at.x) < 3.6:
			continue
		var mat := ShaderMaterial.new()
		mat.shader = STONE_SHADER
		mat.set_shader_parameter(&"seed", rng.randf())
		var stone := MeshInstance3D.new()
		stone.mesh = mesh
		stone.material_override = mat
		var height := rng.randf_range(0.75, 1.25)
		var wide := rng.randf_range(1.2, 1.9)
		stone.scale = Vector3(wide, height, rng.randf_range(0.55, 0.8))
		stone.position = at
		stone.rotation = Vector3(rng.randf_range(-0.05, 0.05), -angle + rng.randf_range(-0.25, 0.25), rng.randf_range(-0.09, 0.09))
		add_child(stone)
	# Two fallen stones lie in the grass beyond the circle.
	for spot in [Vector3(-6.4, 0.0, -1.4), Vector3(6.8, 0.0, 1.0)]:
		var mat := ShaderMaterial.new()
		mat.shader = STONE_SHADER
		mat.set_shader_parameter(&"seed", rng.randf())
		var fallen := MeshInstance3D.new()
		fallen.mesh = mesh
		fallen.material_override = mat
		fallen.scale = Vector3(1.4, 0.8, 0.6)
		fallen.position = spot + Vector3(0.0, 0.3, 0.0)
		fallen.rotation = Vector3(0.0, rng.randf_range(0.0, TAU), deg_to_rad(82.0))
		add_child(fallen)


## Heather and tufts: a few hundred little blobs of purple, magenta and green scattered round the circle.
func _heather() -> void:
	var blob := SphereMesh.new()
	blob.radius = 0.12
	blob.height = 0.16
	blob.radial_segments = 7
	blob.rings = 4
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mat.rim_enabled = true
	mat.rim = 0.3
	mat.rim_tint = 0.5
	blob.material = mat
	var count := 520
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = blob
	multi.instance_count = count
	var palette := [Color("#7b3d9e"), Color("#a24a9c"), Color("#5e2f86"), Color("#3a5a26"), Color("#8a5aa8"), Color("#4a6a2c")]
	var placed := 0
	var guard := 0
	while placed < count and guard < count * 20:
		guard += 1
		var at := Vector2(rng.randf_range(-16.0, 16.0), rng.randf_range(-16.0, 7.5))
		var r := at.length()
		if r < CIRCLE_RADIUS - 0.6 or (at.y > 1.5 and absf(at.x) < 1.2 and r < CIRCLE_RADIUS + 1.5):
			continue
		var size := rng.randf_range(0.7, 2.0) * (1.0 + r * 0.03)
		var basis := Basis.from_euler(Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)).scaled(Vector3(size, size * rng.randf_range(0.8, 1.4), size))
		# A clump right in front of the lens would sit blurred on the edge of the frame, so those are scaled away (the random
		# sequence is untouched, so every other prop stays where it was).
		if at.y > HEATHER_NEAR_LIMIT:
			basis = basis.scaled(Vector3.ZERO)
		multi.set_instance_transform(placed, Transform3D(basis, Vector3(at.x, 0.04, at.y)))
		multi.set_instance_color(placed, palette[rng.randi() % palette.size()] * rng.randf_range(0.75, 1.15))
		placed += 1
	multi.instance_count = placed
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	add_child(instance)


func _hills() -> void:
	var hill_profile := PackedVector2Array([Vector2(0.0, -2.0), Vector2(1.0, -2.0), Vector2(0.96, 0.4), Vector2(0.8, 1.1), Vector2(0.55, 1.6), Vector2(0.28, 1.9), Vector2(0.0, 2.0)])
	var mesh := Lathe.mesh(hill_profile, 32, true)
	var specs := [
		[Vector3(-14.0, 0.0, -30.0), Vector3(16.0, 3.4, 9.0), Color("#3a2a52")],
		[Vector3(9.0, 0.0, -34.0), Vector3(20.0, 4.6, 10.0), Color("#34254a")],
		[Vector3(-30.0, 0.0, -20.0), Vector3(15.0, 3.0, 11.0), Color("#2f2146")],
		[Vector3(32.0, 0.0, -24.0), Vector3(18.0, 3.8, 11.0), Color("#2e2044")],
		[Vector3(0.0, 0.0, -46.0), Vector3(34.0, 7.0, 12.0), Color("#2a1c40")],
	]
	for spec: Array in specs:
		var hill := MeshInstance3D.new()
		hill.mesh = mesh
		hill.material_override = _standard(spec[2] as Color, 1.0)
		hill.position = spec[0] as Vector3
		hill.scale = spec[1] as Vector3
		hill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(hill)


## A lone windswept tree on the nearer hill: a leaning trunk and a flat, lopsided crown.
func _tree() -> void:
	var tree := Node3D.new()
	add_child(tree)
	tree.position = Vector3(-11.5, 6.4, -27.0)
	tree.rotation_degrees.z = -7.0
	var bark := _standard(Color("#1d1428"), 1.0)
	var leaf := _standard(Color("#2a2140"), 1.0)
	var trunk := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.14
	cone.bottom_radius = 0.32
	cone.height = 3.6
	trunk.mesh = cone
	trunk.material_override = bark
	trunk.position = Vector3(0.0, 1.8, 0.0)
	tree.add_child(trunk)
	for crown in [Vector3(0.6, 3.9, 0.0), Vector3(-0.9, 3.5, 0.2), Vector3(1.9, 3.6, -0.2), Vector3(-0.2, 4.2, 0.1)]:
		var blob := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 1.1
		sphere.height = 1.1
		blob.mesh = sphere
		blob.material_override = leaf
		blob.position = crown
		blob.scale = Vector3(1.7, 0.7, 1.0)
		tree.add_child(blob)


## Three flat sheets of drifting mist at different heights. They are far wider than the circle and fade out toward the camera.
func _mist() -> void:
	var specs := [[0.08, 0.75, 0.05, 0.22], [0.35, 0.5, 0.035, 0.17], [0.85, 0.28, 0.025, 0.13]]
	for spec: Array in specs:
		var mat := ShaderMaterial.new()
		mat.shader = MIST_SHADER
		mat.set_shader_parameter(&"density", spec[1])
		mat.set_shader_parameter(&"speed", spec[2])
		mat.set_shader_parameter(&"scale", spec[3])
		var sheet := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(70.0, 70.0)
		sheet.mesh = plane
		sheet.material_override = mat
		sheet.position = Vector3(0.0, spec[0], -10.0)
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sheet)
		mist_sheets.append(sheet)


## Fireflies: soft warm dots that wander on slow loops and glint. They keep to the far side of the circle and the flanks, so
## none drifts between the lens and a face.
func _fireflies() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = GLOW_SHADER
	mat.set_shader_parameter(&"drift", 0.6)
	mat.set_shader_parameter(&"blink", 1.0)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = mat
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.use_custom_data = true
	multi.mesh = quad
	multi.instance_count = FIREFLY_COUNT
	for i in FIREFLY_COUNT:
		var at := Vector3(rng.randf_range(-7.5, 7.5), rng.randf_range(0.25, 2.6), rng.randf_range(-8.0, -0.6))
		var size := rng.randf_range(0.06, 0.12)
		multi.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), at))
		multi.set_instance_color(i, Color(0.95, 1.0, 0.45).lerp(Color(1.0, 0.8, 0.4), rng.randf()))
		multi.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, rng.randf()))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.custom_aabb = AABB(Vector3(-12.0, -1.0, -14.0), Vector3(24.0, 8.0, 14.0))
	add_child(instance)
