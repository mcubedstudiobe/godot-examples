class_name Scenery
extends Node3D
## The glowing mushroom forest at dusk, built from code with a seeded random generator, so it is
## the same forest every run: a mossy floor, the winding path, grass that sways, mushrooms from
## knee height to taller than a house, fireflies and spores, a dusk sky, two lights and fog.

const SEED := 20261130
const SKY_SHADER := preload("res://sky.gdshader")
const GROUND_SHADER := preload("res://ground.gdshader")
const PATH_SHADER := preload("res://path.gdshader")
const GRASS_SHADER := preload("res://grass.gdshader")
const CAP_SHADER := preload("res://cap.gdshader")
const STEM_SHADER := preload("res://stem.gdshader")
const SPORE_SHADER := preload("res://spores.gdshader")

## Mushroom colours: a body, the lighter spots, and the glow.
const THEMES: Array[Dictionary] = [
	{"body": Color(0.78, 0.16, 0.5), "spot": Color(1.0, 0.72, 0.85), "glow": Color(1.0, 0.25, 0.6)},
	{"body": Color(0.08, 0.55, 0.62), "spot": Color(0.7, 1.0, 0.95), "glow": Color(0.15, 0.9, 0.9)},
	{"body": Color(0.9, 0.42, 0.1), "spot": Color(1.0, 0.85, 0.5), "glow": Color(1.0, 0.55, 0.12)},
	{"body": Color(0.4, 0.22, 0.85), "spot": Color(0.85, 0.75, 1.0), "glow": Color(0.55, 0.35, 1.0)},
]

var rng := RandomNumberGenerator.new()
var cap_materials: Array[ShaderMaterial] = []
var stem_materials: Array[ShaderMaterial] = []
var cap_meshes: Array[ArrayMesh] = []
var stem_mesh: ArrayMesh


func build() -> void:
	rng.seed = SEED
	for theme in THEMES:
		var cap := ShaderMaterial.new()
		cap.shader = CAP_SHADER
		cap.set_shader_parameter(&"body", theme["body"])
		cap.set_shader_parameter(&"spot", theme["spot"])
		cap.set_shader_parameter(&"glow", theme["glow"])
		cap_materials.append(cap)
		var stem := ShaderMaterial.new()
		stem.shader = STEM_SHADER
		stem.set_shader_parameter(&"glow", theme["glow"])
		stem_materials.append(stem)
	# Three cap shapes (radius 1, height 1; scaled per mushroom): a dome, a flat button and a tall bell.
	for shape: Array in [[0.5, 1.0], [0.28, 1.0], [0.8, 0.9]]:
		cap_meshes.append(Lathe.mesh(PackedVector2Array(_cap_profile(shape[0], shape[1])), 44, true))
	stem_mesh = Lathe.mesh(PackedVector2Array(_stem_profile()), 20, true)
	_environment()
	_lights()
	_ground()
	_hills()
	_path()
	_grass()
	_mushrooms()
	_spores()


## A cap from underneath its middle, out along the gills, round the lip and up over the dome.
func _cap_profile(height: float, round_top: float) -> Array[Vector2]:
	var h := height
	var points: Array[Vector2] = [
		Vector2(0.0, 0.3 * h), Vector2(0.35, 0.2 * h), Vector2(0.7, 0.08 * h), Vector2(0.96, 0.0), Vector2(1.0, 0.05 * h),
		Vector2(0.98, 0.14 * h), Vector2(0.9, 0.38 * h * round_top), Vector2(0.72, 0.62 * h * round_top),
		Vector2(0.46, 0.84 * h), Vector2(0.2, 0.96 * h), Vector2(0.0, h),
	]
	return points


## A stem of height 1 and radius 1 that flares at the foot and under the cap.
func _stem_profile() -> Array[Vector2]:
	return [Vector2(0.0, 0.0), Vector2(1.5, 0.0), Vector2(1.25, 0.05), Vector2(0.95, 0.25), Vector2(0.8, 0.55),
			Vector2(0.9, 0.85), Vector2(1.0, 1.0), Vector2(0.0, 1.0)]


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
	env.ambient_light_color = Color(0.28, 0.42, 0.62)
	env.ambient_light_energy = 0.8
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_strength = 1.0
	env.glow_bloom = 0.12
	env.glow_hdr_threshold = 0.95
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.fog_enabled = true
	env.fog_light_color = Color(0.7, 0.28, 0.4)
	env.fog_density = 0.016
	env.fog_sky_affect = 0.3
	env.fog_aerial_perspective = 0.6
	env.volumetric_fog_enabled = false
	env.volumetric_fog_density = 0.012
	env.volumetric_fog_albedo = Color(0.75, 0.55, 0.9)
	env.volumetric_fog_emission = Color(0.12, 0.05, 0.2)
	env.volumetric_fog_emission_energy = 0.6
	env.volumetric_fog_length = 48.0
	env.volumetric_fog_anisotropy = 0.5
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 2.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.12
	var holder := WorldEnvironment.new()
	holder.environment = env
	add_child(holder)


## The key: the last warm light of the day, low and from the camera's side. The rim: a cool blue
## from behind the plush that outlines it against the glowing forest.
func _lights() -> void:
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.72, 0.5)
	key.light_energy = 1.5
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	key.directional_shadow_max_distance = 36.0
	key.light_angular_distance = 1.5
	key.light_volumetric_fog_energy = 1.6
	add_child(key)
	key.look_at_from_position(Vector3.ZERO, Vector3(-0.35, -0.42, -1.0), Vector3.UP)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.4, 0.55, 1.0)
	rim.light_energy = 1.6
	rim.light_specular = 1.4
	rim.light_volumetric_fog_energy = 0.4
	add_child(rim)
	rim.look_at_from_position(Vector3.ZERO, Vector3(0.3, -0.25, 1.0), Vector3.UP)


func _ground() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(420.0, 420.0)
	ground.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = GROUND_SHADER
	ground.material_override = mat
	ground.position = Vector3(0.0, 0.0, 65.0)
	add_child(ground)


## A ring of low dark hills far out, so the ground never runs flat to a ruler-straight horizon.
func _hills() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centre := Vector3(0.0, 0.0, 65.0)
	var around := 220
	var noise := FastNoiseLite.new()
	noise.seed = SEED
	noise.frequency = 0.03
	var rings := [[150.0, -4.0], [175.0, 1.0], [215.0, 1.0]]
	var rows: Array = []
	for ring: Array in rings:
		var row: Array[Vector3] = []
		for k in around + 1:
			var a := TAU * k / around
			var n := noise.get_noise_2d(cos(a) * 40.0, sin(a) * 40.0)
			var h := float(ring[1]) * (2.0 + 12.0 * (0.5 + 0.5 * n)) if float(ring[1]) > 0.0 else -4.0
			row.append(centre + Vector3(cos(a) * float(ring[0]), h, sin(a) * float(ring[0])))
		rows.append(row)
	for r in rows.size() - 1:
		for k in around:
			var a: Vector3 = rows[r][k]
			var b: Vector3 = rows[r][k + 1]
			var c: Vector3 = rows[r + 1][k]
			var d: Vector3 = rows[r + 1][k + 1]
			for v: Vector3 in [a, c, b, b, c, d]:
				st.add_vertex(v)
	st.generate_normals()
	var hills := MeshInstance3D.new()
	hills.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.1, 0.06, 0.2)
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	hills.material_override = mat
	hills.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(hills)


func _path() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := 0.5
	var width := Trail.HALF_WIDTH * 1.15
	var count := int(Trail.length() / step)
	for i in count:
		var a := i * step
		var b := (i + 1) * step
		var a0 := Trail.place(a, -width) + Vector3.UP * 0.02
		var a1 := Trail.place(a, width) + Vector3.UP * 0.02
		var b0 := Trail.place(b, -width) + Vector3.UP * 0.02
		var b1 := Trail.place(b, width) + Vector3.UP * 0.02
		for corner in [[a0, 0.0, a], [a1, 1.0, a], [b0, 0.0, b], [b0, 0.0, b], [a1, 1.0, a], [b1, 1.0, b]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(corner[1], corner[2]))
			st.add_vertex(corner[0])
	var ribbon := MeshInstance3D.new()
	ribbon.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = PATH_SHADER
	ribbon.material_override = mat
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ribbon)


## A tuft of five blades that leans and tapers.
func _tuft_mesh() -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for b in 5:
		var angle := b * TAU / 5.0 + 0.4
		var dir := Vector3(cos(angle), 0.0, sin(angle))
		var side := Vector3(-dir.z, 0.0, dir.x)
		var height := 0.36 + 0.14 * fmod(b * 0.618, 1.0)
		var lean := 0.12 + 0.08 * fmod(b * 0.37, 1.0)
		var base := verts.size()
		for k in 4:
			var t := k / 3.0
			var w := 0.035 * (1.0 - t * 0.92)
			var centre := dir * (0.04 + lean * t * t) + Vector3.UP * height * t
			verts.append(centre - side * w)
			verts.append(centre + side * w)
			normals.append(Vector3.UP)
			normals.append(Vector3.UP)
		for k in 3:
			var i := base + k * 2
			indices.append_array([i, i + 1, i + 2, i + 1, i + 3, i + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _grass() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _tuft_mesh()
	var count := 5200
	mm.instance_count = count
	var length := Trail.length()
	for i in count:
		var along := rng.randf_range(-6.0, length + 6.0)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var away := Trail.HALF_WIDTH * 0.9 + pow(rng.randf(), 1.8) * 16.0
		var spot := Trail.place(along, side * away)
		var size := rng.randf_range(0.5, 1.0)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(size, size, size))
		mm.set_instance_transform(i, Transform3D(basis, spot))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = GRASS_SHADER
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## One mushroom: a stem and a cap, `height` metres tall to the underside of the cap.
func _mushroom(at: Vector3, theme: int, height: float, radius: float, shape: int, tilt: float = 0.0) -> void:
	var root := Node3D.new()
	root.position = at
	root.rotation = Vector3(tilt * rng.randf_range(-1.0, 1.0), rng.randf() * TAU, tilt * rng.randf_range(-1.0, 1.0))
	add_child(root)
	var stem := MeshInstance3D.new()
	stem.mesh = stem_mesh
	stem.material_override = stem_materials[theme]
	var stem_radius := radius * 0.2
	stem.scale = Vector3(stem_radius, height, stem_radius)
	root.add_child(stem)
	var cap := MeshInstance3D.new()
	cap.mesh = cap_meshes[shape]
	cap.material_override = cap_materials[theme]
	cap.position = Vector3(0.0, height * 0.97, 0.0)
	cap.scale = Vector3(radius, radius, radius)
	root.add_child(cap)


## A mushroom's glow, as a light that colours the ground and the plush near it.
func _glow(at: Vector3, theme: int, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = THEMES[theme]["glow"]
	light.light_energy = energy
	light.omni_range = reach
	light.light_volumetric_fog_energy = 1.0
	light.position = at
	add_child(light)


func _mushrooms() -> void:
	var length := Trail.length()
	var last := Trail.place(Trail.LAST_ALONG, Trail.LAST_ACROSS)
	# Small ones, close to the path on both sides, in clumps.
	for clump in 46:
		var along := rng.randf_range(-4.0, length)
		var side := -1.0 if rng.randf() < 0.65 else 1.0
		var away := Trail.HALF_WIDTH + (1.0 if side < 0.0 else 2.2) + rng.randf() * 6.0
		var theme := rng.randi() % THEMES.size()
		for k in rng.randi_range(2, 4):
			var p := Trail.place(along + rng.randf_range(-1.0, 1.0), side * (away + rng.randf_range(-0.6, 0.6)))
			var radius := rng.randf_range(0.22, 0.55)
			if side > 0.0:
				radius = minf(radius, 0.3)
			_mushroom(p, theme, radius * rng.randf_range(1.2, 2.2), radius, rng.randi() % 3, 0.12)
	# Medium ones with a light each, so pools of colour lie along the path.
	var next_theme := 0
	for i in 16:
		var along := 12.0 + i * (length - 18.0) / 16.0 + rng.randf_range(-2.0, 2.0)
		# The camera rides on the right, so the right-hand side stays clear nearby.
		var side := 1.0 if i % 3 == 0 else -1.0
		var away := (Trail.HALF_WIDTH + 2.4 + rng.randf() * 2.2) if side < 0.0 else (7.5 + rng.randf() * 3.0)
		var p := Trail.place(along, side * away)
		var radius := rng.randf_range(0.9, 1.4)
		var height := radius * rng.randf_range(1.2, 1.8)
		_mushroom(p, next_theme, height, radius, i % 3)
		_glow(p + Vector3(0.0, height * 0.8, 0.0), next_theme, 2.4, 9.0)
		next_theme = (next_theme + 1) % THEMES.size()
	# Tall ones that make the roof, further out, and some far away that fade into the fog.
	for i in 34:
		var along := rng.randf_range(10.0, length + 6.0)
		var side := -1.0 if i % 2 == 0 else 1.0
		var away := (8.5 + rng.randf() * 14.0) if side < 0.0 else (12.0 + rng.randf() * 14.0)
		var p := Trail.place(along, side * away)
		var radius := rng.randf_range(2.4, 4.5)
		_mushroom(p, rng.randi() % THEMES.size(), radius * rng.randf_range(1.6, 2.4), radius, rng.randi() % 3, 0.04)
	for i in 110:
		var along := rng.randf_range(-20.0, length + 20.0)
		var side := -1.0 if i % 2 == 0 else 1.0
		var p := Trail.place(along, side * (24.0 + rng.randf() * 60.0))
		var radius := rng.randf_range(4.0, 8.0)
		_mushroom(p, rng.randi() % THEMES.size(), radius * rng.randf_range(1.5, 2.6), radius, rng.randi() % 3, 0.03)
	# A ring of small glowing mushrooms round the last coin, with their own light.
	var out := Trail.right(Trail.LAST_ALONG)
	var onward := Trail.heading(Trail.LAST_ALONG)
	for k in 14:
		var a := k * TAU / 14.0 + 0.3
		var offset := out * cos(a) * 1.7 + onward * sin(a) * 1.7
		# Only behind and beside the coin, away from the camera: nothing grows between the lens and the plush.
		if sin(a) > 0.1 or cos(a) > 0.5:
			continue
		var spot := last + offset
		var radius := rng.randf_range(0.28, 0.42)
		_mushroom(spot, 2, radius * 1.6, radius, k % 3, 0.1)
	_glow(last + Vector3(0.0, 0.9, 0.0), 2, 3.2, 7.0)


## Fireflies (warm, bigger) and spores (cool, tiny) scattered along the path; the shader moves them.
func _spores() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	var count := 1250
	mm.instance_count = count
	var length := Trail.length()
	for i in count:
		var along := rng.randf_range(-6.0, length)
		var spot := Trail.place(along, rng.randf_range(-12.0, 12.0)) + Vector3(0.0, rng.randf_range(0.4, 3.4), 0.0)
		if i >= 900:
			# Glowing spores low over the path and its verges.
			spot = Trail.place(along, rng.randf_range(-2.8, 2.8)) + Vector3(0.0, rng.randf_range(0.1, 1.0), 0.0)
		var firefly := i % 4 == 0 and i < 900
		var size := rng.randf_range(0.13, 0.2) if firefly else rng.randf_range(0.04, 0.08) * (1.5 if i >= 900 else 1.0)
		var colour := Color(1.0, 0.85, 0.35) if firefly else (Color(0.5, 0.95, 1.0) if i % 3 == 0 else Color(1.0, 0.6, 0.85))
		colour.a = rng.randf()
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), spot))
		mm.set_instance_custom_data(i, colour)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = SPORE_SHADER
	node.material_override = mat
	node.extra_cull_margin = 200.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
