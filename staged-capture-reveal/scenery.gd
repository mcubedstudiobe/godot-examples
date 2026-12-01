class_name Scenery
extends Node3D
## A misty morning meadow: dew on the grass, wildflowers, a low gold sun behind the trees on the right and mist lying in layers
## between the trees and the camera. It is built from code with a seeded generator, so it is the same meadow every run. The wind,
## the mist and the drifting pollen run on shader time, so they keep moving while the game is held.
##
## The light is three lights on purpose: a warm low sun from the front left that models the plush and the glass, a soft cool fill
## from the other side so no shadow hides a face, and a pale gold rim from behind, where the sun glows in the sky.

const SEED := 20261203
const GROUND_SHADER := preload("res://meadow_ground.gdshader")
const BLADE_SHADER := preload("res://blades.gdshader")
const FLOWER_SHADER := preload("res://bloom_flower.gdshader")
const STEM_SHADER := preload("res://stem.gdshader")
const DEW_SHADER := preload("res://dew.gdshader")
const MIST_SHADER := preload("res://mist.gdshader")
const MOTE_SHADER := preload("res://motes.gdshader")
const SKY_SHADER := preload("res://sky.gdshader")
const CANOPY_SHADER := preload("res://canopy.gdshader")

## Where the plush stands and where the capsule lands, so the grass and flowers keep clear of them.
const PLUSH_AT := Vector3(-0.58, 0.0, 0.0)
const LANDING_AT := Vector3(0.46, 0.0, 0.2)
const BLADES := 9000
const FLOWERS := 150
const DEW := 240
const BLADE_HEIGHT := 0.25
const FLOWER_STEM := 0.25

var rng := RandomNumberGenerator.new()


func build() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.seed = SEED
	_environment()
	_lights()
	_ground()
	_blades()
	_flowers()
	_dew()
	_trees()
	_mist()
	_motes()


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
	env.ambient_light_sky_contribution = 0.9
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.78
	env.tonemap_white = 5.0
	env.glow_enabled = true
	env.glow_intensity = 0.3
	env.glow_strength = 0.9
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.15
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	# Mist thickens with distance and hugs the ground, so the tree line falls back into pale gold.
	env.fog_enabled = true
	env.fog_light_color = Color("#e5e2d6")
	env.fog_density = 0.014
	env.fog_sky_affect = 0.25
	env.fog_sun_scatter = 0.35
	env.fog_aerial_perspective = 0.55
	env.fog_height = 0.35
	env.fog_height_density = 0.18
	env.ssao_enabled = true
	env.ssao_radius = 0.5
	env.ssao_intensity = 1.1
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.14
	env.adjustment_saturation = 1.18
	var holder := WorldEnvironment.new()
	holder.environment = env
	add_child(holder)


func _lights() -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.86, 0.66)
	sun.light_energy = 2.1
	sun.light_specular = 0.8
	sun.shadow_enabled = true
	sun.shadow_blur = 2.2
	sun.shadow_opacity = 0.7
	sun.light_angular_distance = 1.6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 9.0
	add_child(sun)
	sun.look_at_from_position(Vector3.ZERO, Vector3(0.62, -0.5, -0.6), Vector3.UP)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.74, 0.84, 1.0)
	fill.light_energy = 0.75
	fill.shadow_enabled = false
	add_child(fill)
	fill.look_at_from_position(Vector3.ZERO, Vector3(-0.5, -0.35, -0.8), Vector3.UP)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(1.0, 0.82, 0.55)
	rim.light_energy = 1.3
	rim.light_specular = 1.0
	rim.shadow_enabled = false
	add_child(rim)
	rim.look_at_from_position(Vector3.ZERO, Vector3(-0.5, -0.17, 0.85), Vector3.UP)


func _ground() -> void:
	var plane := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(160.0, 160.0)
	plane.mesh = mesh
	var material := ShaderMaterial.new()
	material.shader = GROUND_SHADER
	plane.material_override = material
	add_child(plane)


## How tall the grass may stand at a spot: short round the plush's feet and the landing place, tall further out.
func _grass_height(x: float, z: float) -> float:
	var near := minf(Vector2(x - PLUSH_AT.x, z - PLUSH_AT.z).length() / 0.9, Vector2(x - LANDING_AT.x, z - LANDING_AT.z).length() / 0.75)
	return lerpf(0.07, 1.0, smoothstep(0.35, 1.7, near))


func _blades() -> void:
	var mesh := ArrayMesh.new()
	var rows := 5
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in rows:
		var t := float(i) / float(rows - 1)
		var y := t * BLADE_HEIGHT
		var half := 0.0085 * pow(1.0 - t, 0.75) + 0.0008
		var bend := 0.22 * t * t * BLADE_HEIGHT
		verts.append(Vector3(-half, y, bend))
		verts.append(Vector3(half, y, bend))
		normals.append(Vector3(0.0, 0.35, 0.94).normalized())
		normals.append(Vector3(0.0, 0.35, 0.94).normalized())
		uvs.append(Vector2(0.0, t))
		uvs.append(Vector2(1.0, t))
	for i in rows - 1:
		var a := i * 2
		indices.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	multi.mesh = mesh
	multi.instance_count = BLADES
	var placed := 0
	var tries := 0
	while placed < BLADES and tries < BLADES * 6:
		tries += 1
		var x := rng.randf_range(-3.6, 3.6)
		var z := rng.randf_range(-3.0, 2.4)
		var height := _grass_height(x, z)
		# Thin the grass out where it is short, so a bare patch round the feet reads as trodden turf, not a rug.
		if rng.randf() > 0.25 + 0.75 * height:
			continue
		var h := height * rng.randf_range(0.7, 1.15) * BLADE_HEIGHT * 1.15
		var scale_y := h / BLADE_HEIGHT
		var yaw := rng.randf() * TAU
		var lean := rng.randf_range(-0.28, 0.28)
		var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean) * Basis.from_scale(Vector3(rng.randf_range(0.8, 1.3), scale_y, 1.0))
		multi.set_instance_transform(placed, Transform3D(basis, Vector3(x, 0.0, z)))
		var tone := Vector3(0.85, 1.0, 0.8).lerp(Vector3(1.05, 1.1, 0.7), rng.randf())
		multi.set_instance_custom_data(placed, Color(tone.x, tone.y, tone.z, 1.0))
		placed += 1
	multi.visible_instance_count = placed
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	var material := ShaderMaterial.new()
	material.shader = BLADE_SHADER
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Wildflowers: a thin stem and a camera-facing head, in five colours, kept clear of the plush and the capsule.
func _flowers() -> void:
	var mesh := ArrayMesh.new()
	var rows := 4
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in rows:
		var t := float(i) / float(rows - 1)
		var y := t * FLOWER_STEM
		var bend := 0.1 * t * t * FLOWER_STEM
		verts.append(Vector3(-0.0035, y, bend))
		verts.append(Vector3(0.0035, y, bend))
		normals.append(Vector3(0.0, 0.0, 1.0))
		normals.append(Vector3(0.0, 0.0, 1.0))
	for i in rows - 1:
		var a := i * 2
		indices.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	var stem_arrays := []
	stem_arrays.resize(Mesh.ARRAY_MAX)
	stem_arrays[Mesh.ARRAY_VERTEX] = verts
	stem_arrays[Mesh.ARRAY_NORMAL] = normals
	stem_arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, stem_arrays)
	var half := 0.036
	var top := FLOWER_STEM + 0.1 * FLOWER_STEM
	var head_verts := PackedVector3Array([Vector3(-half, top - half, 0.0), Vector3(half, top - half, 0.0), Vector3(-half, top + half, 0.0), Vector3(half, top + half, 0.0)])
	var head_arrays := []
	head_arrays.resize(Mesh.ARRAY_MAX)
	head_arrays[Mesh.ARRAY_VERTEX] = head_verts
	head_arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	head_arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 1, 3, 2])
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, head_arrays)
	var stem_material := ShaderMaterial.new()
	stem_material.shader = STEM_SHADER
	var head_material := ShaderMaterial.new()
	head_material.shader = FLOWER_SHADER
	head_material.set_shader_parameter(&"head", top)
	mesh.surface_set_material(0, stem_material)
	mesh.surface_set_material(1, head_material)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	multi.mesh = mesh
	multi.instance_count = FLOWERS
	var tints: Array[Color] = [Color(0.98, 0.97, 0.9), Color(1.0, 0.8, 0.16), Color(0.96, 0.5, 0.7), Color(0.7, 0.56, 0.96), Color(0.46, 0.64, 1.0)]
	var placed := 0
	var tries := 0
	while placed < FLOWERS and tries < FLOWERS * 20:
		tries += 1
		var x := rng.randf_range(-3.0, 3.0)
		var z := rng.randf_range(-2.4, 2.2)
		if Vector2(x - PLUSH_AT.x, z - PLUSH_AT.z).length() < 0.55 or Vector2(x - LANDING_AT.x, z - LANDING_AT.z).length() < 0.5:
			continue
		var s := rng.randf_range(0.6, 1.3) * (0.7 + 0.5 * smoothstep(0.4, 1.8, minf(Vector2(x - PLUSH_AT.x, z - PLUSH_AT.z).length(), Vector2(x - LANDING_AT.x, z - LANDING_AT.z).length())))
		var basis := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12)) * Basis.from_scale(Vector3.ONE * s)
		multi.set_instance_transform(placed, Transform3D(basis, Vector3(x, 0.0, z)))
		var tint := tints[rng.randi() % tints.size()]
		multi.set_instance_custom_data(placed, tint)
		placed += 1
	multi.visible_instance_count = placed
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Beads of dew: tiny soft glints sitting on the blades, each flickering on its own phase.
func _dew() -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	multi.mesh = quad
	multi.instance_count = DEW
	for i in DEW:
		var x := rng.randf_range(-2.8, 2.8)
		var z := rng.randf_range(-2.0, 2.0)
		var y := rng.randf_range(0.03, 0.2) * clampf(_grass_height(x, z) + 0.2, 0.2, 1.0)
		var size := rng.randf_range(0.012, 0.026)
		multi.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(x, y, z)))
		multi.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), 0.0, 0.0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	var material := ShaderMaterial.new()
	material.shader = DEW_SHADER
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## A tree line in several rows, each hazier than the last: round canopies on slim trunks.
func _trees() -> void:
	var canopy := SphereMesh.new()
	canopy.radial_segments = 40
	canopy.rings = 20
	canopy.radius = 1.0
	canopy.height = 2.0
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.55
	trunk.bottom_radius = 1.0
	trunk.height = 1.0
	trunk.radial_segments = 16
	var canopies := MultiMesh.new()
	canopies.transform_format = MultiMesh.TRANSFORM_3D
	canopies.use_custom_data = true
	canopies.mesh = canopy
	var trunks := MultiMesh.new()
	trunks.transform_format = MultiMesh.TRANSFORM_3D
	trunks.mesh = trunk
	var blobs: Array[Dictionary] = []
	var stems: Array[Transform3D] = []
	var rows := [[-9.0, 6.5], [-13.0, 7.5], [-19.0, 9.0], [-27.0, 11.0], [-38.0, 13.0]]
	for row in rows:
		var z: float = row[0]
		var tall: float = row[1]
		var x := -34.0 + rng.randf_range(0.0, 3.0)
		while x < 34.0:
			var h := tall * rng.randf_range(0.7, 1.25)
			var r := h * rng.randf_range(0.2, 0.3)
			var at := Vector3(x, 0.0, z + rng.randf_range(-1.2, 1.2))
			stems.append(Transform3D(Basis.from_scale(Vector3(0.12 * h * 0.35, h * 0.55, 0.12 * h * 0.35)), at + Vector3(0.0, h * 0.275, 0.0)))
			var hue := rng.randf()
			for k in 3:
				var kr := r * (1.0 - 0.18 * k) * rng.randf_range(0.85, 1.1)
				var ky := h * (0.55 + 0.19 * k)
				blobs.append({"at": at + Vector3(rng.randf_range(-0.3, 0.3) * r, ky, rng.randf_range(-0.3, 0.3) * r), "r": kr, "hue": hue})
			x += rng.randf_range(r * 1.2, r * 2.4 + 2.0)
	canopies.instance_count = blobs.size()
	for i in blobs.size():
		var b: Dictionary = blobs[i]
		var r: float = b["r"]
		canopies.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(r, r * 0.88, r)), b["at"]))
		canopies.set_instance_custom_data(i, Color(float(b["hue"]), 0.0, 0.0, 0.0))
	trunks.instance_count = stems.size()
	for i in stems.size():
		trunks.set_instance_transform(i, stems[i])
	var canopy_node := MultiMeshInstance3D.new()
	canopy_node.multimesh = canopies
	var canopy_material := ShaderMaterial.new()
	canopy_material.shader = CANOPY_SHADER
	canopy_node.material_override = canopy_material
	canopy_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(canopy_node)
	var trunk_node := MultiMeshInstance3D.new()
	trunk_node.multimesh = trunks
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color("#4a3a2c")
	bark.roughness = 1.0
	trunk_node.material_override = bark
	trunk_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trunk_node)
	# Low hills behind the last row, so the tree line has something to stand on.
	for i in 4:
		var hill := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radial_segments = 48
		ball.rings = 24
		hill.mesh = ball
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("#6f8f78")
		m.roughness = 1.0
		hill.material_override = m
		hill.position = Vector3(-26.0 + 20.0 * i + rng.randf_range(-4.0, 4.0), -9.0, -52.0)
		hill.scale = Vector3(26.0, 13.0, 16.0)
		hill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(hill)


## Mist lying in layers: each bank is one big soft plane, drifting at its own pace.
func _mist() -> void:
	var banks := [
		{"z": -5.5, "y": 0.55, "w": 22.0, "h": 2.4, "strength": 0.22, "seed": 1.0, "drift": 0.011},
		{"z": -9.5, "y": 1.1, "w": 34.0, "h": 4.0, "strength": 0.34, "seed": 7.0, "drift": -0.008},
		{"z": -15.0, "y": 1.9, "w": 50.0, "h": 6.0, "strength": 0.42, "seed": 13.0, "drift": 0.006},
		{"z": -23.0, "y": 3.2, "w": 70.0, "h": 8.0, "strength": 0.44, "seed": 21.0, "drift": -0.005},
	]
	for bank in banks:
		var plane := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(bank["w"], bank["h"])
		plane.mesh = quad
		var material := ShaderMaterial.new()
		material.shader = MIST_SHADER
		material.set_shader_parameter(&"strength", bank["strength"])
		material.set_shader_parameter(&"seed", bank["seed"])
		material.set_shader_parameter(&"drift", bank["drift"])
		plane.material_override = material
		plane.position = Vector3(0.0, bank["y"], bank["z"])
		plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(plane)


## Pollen and dust drifting in the low sun.
func _motes() -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	multi.mesh = quad
	multi.instance_count = 36
	for i in 36:
		var at := Vector3(rng.randf_range(-2.4, 2.4), rng.randf_range(0.5, 2.0), rng.randf_range(-1.6, 1.6))
		multi.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.014, 0.03)), at))
		multi.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, rng.randf()))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	var material := ShaderMaterial.new()
	material.shader = MOTE_SHADER
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
