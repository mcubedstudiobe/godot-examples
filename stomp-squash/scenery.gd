class_name Scenery
extends Node3D
## An autumn forest floor in low gold light, built from code with a seeded random generator, so it is the same forest every run:
## a floor of fallen leaves and moss, three giant leaves to stand on, a mossy log, acorns, big dark trunks behind (blurred by
## the camera's depth of field), a gold haze, shafts of sun, drifting leaves and dust. The key light is warm and low, a rim
## light comes over the trunks, and a soft fill keeps every plush readable.
##
## Everything that drifts runs on `ambient_clock`, a global shader value this node advances by real seconds (the frame's scaled
## delta divided by the scale it was made with, see real_time.gd), and it keeps processing when the tree is paused. So the haze and the leaves keep moving
## while the game is held for a few frames and while the video's own holds dwell on a moment.

const SEED := 20261201
const SKY_SHADER := preload("res://sky.gdshader")
const GROUND_SHADER := preload("res://ground.gdshader")
const BARK_SHADER := preload("res://bark.gdshader")
const LEAF_SHADER := preload("res://leaf.gdshader")
const HAZE_SHADER := preload("res://haze.gdshader")
const SHAFT_SHADER := preload("res://shaft.gdshader")
const FALLING_LEAF_SHADER := preload("res://falling_leaf.gdshader")
const MOTE_SHADER := preload("res://mote.gdshader")
const PINECONE_SHADER := preload("res://pinecone.gdshader")

const TRUNK_COUNT := 22
const FALLING_LEAVES := 46
const MOTES := 70
## The ambient clock: real seconds since the scene began.
var clock := 0.0
var rng := RandomNumberGenerator.new()
var environment := Environment.new()
var sun := DirectionalLight3D.new()
var rim := DirectionalLight3D.new()
var fill := DirectionalLight3D.new()


func build() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.seed = SEED
	_environment()
	_lights()
	_ground()
	_leaves()
	_log()
	_trunks()
	_acorns()
	_mushrooms()
	_twigs()
	_haze()
	_shafts()
	_falling_leaves()
	_motes()


func _process(delta: float) -> void:
	clock += RealTime.seconds(delta)
	RenderingServer.global_shader_parameter_set(&"ambient_clock", clock)


func _environment() -> void:
	var sky_material := ShaderMaterial.new()
	sky_material.shader = SKY_SHADER
	var sky := Sky.new()
	sky.sky_material = sky_material
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_sky_contribution = 0.85
	environment.ambient_light_energy = 0.95
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = 1.0
	environment.tonemap_white = 6.0
	environment.glow_enabled = true
	environment.glow_intensity = 0.6
	environment.glow_strength = 1.0
	environment.glow_bloom = 0.04
	environment.glow_hdr_threshold = 1.0
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	environment.fog_enabled = true
	environment.fog_light_color = Color("#e3a95e")
	environment.fog_light_energy = 1.0
	environment.fog_density = 0.022
	environment.fog_sky_affect = 0.6
	environment.fog_aerial_perspective = 0.5
	environment.ssao_enabled = true
	environment.ssao_radius = 0.7
	environment.ssao_intensity = 1.2
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.06
	environment.adjustment_saturation = 1.18
	var holder := WorldEnvironment.new()
	holder.environment = environment
	add_child(holder)


## A warm low sun from the camera's left casts the shadows toward the back and the right; an amber rim comes over the trunks from
## behind; and a soft green-gold fill from the front lifts every shadow, so no plush, enemy or score is ever lost in one.
func _lights() -> void:
	sun.light_color = Color(1.0, 0.8, 0.55)
	sun.light_energy = 2.0
	sun.light_specular = 0.8
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 22.0
	add_child(sun)
	sun.look_at_from_position(Vector3.ZERO, Vector3(0.55, -0.55, -0.45), Vector3.UP)
	rim.light_color = Color(1.0, 0.62, 0.3)
	rim.light_energy = 1.3
	rim.shadow_enabled = false
	add_child(rim)
	rim.look_at_from_position(Vector3.ZERO, Vector3(-0.4, -0.3, 0.9), Vector3.UP)
	fill.light_color = Color(0.7, 0.85, 0.8)
	fill.light_energy = 0.75
	fill.shadow_enabled = false
	add_child(fill)
	fill.look_at_from_position(Vector3.ZERO, Vector3(-0.3, -0.35, -0.9), Vector3.UP)


func _standard(colour: Color, roughness := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = roughness
	return m


func _ground() -> void:
	var plane := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(160.0, 80.0)
	plane.mesh = mesh
	var material := ShaderMaterial.new()
	material.shader = GROUND_SHADER
	plane.material_override = material
	plane.position = Vector3(15.0, 0.0, -28.0)
	add_child(plane)


## The three giant leaves, each lying on acorns, with the collision box a leaf stands on built in Course.
func _leaves() -> void:
	for spec: Dictionary in Course.LEAVES:
		var x0: float = spec["x0"]
		var x1: float = spec["x1"]
		var top: float = spec["top"]
		var length := x1 - x0
		var material := ShaderMaterial.new()
		material.shader = LEAF_SHADER
		material.set_shader_parameter(&"seed_value", spec["seed"])
		var leaf := MeshInstance3D.new()
		leaf.mesh = LeafMesh.build(length, spec["width"], 0.09, 0.2)
		leaf.material_override = material
		var forward: float = spec["dir"]
		# The leaf's stem is at its local origin and its tip at +x; a leaf that points left is turned half way round.
		leaf.position = Vector3(x0 if forward > 0.0 else x1, top - 0.012, 0.0)
		leaf.rotation.y = 0.0 if forward > 0.0 else PI
		add_child(leaf)
		# Two big acorns under it, one near each end, are what it lies on.
		for k in 2:
			var along := x0 + length * (0.22 if k == 0 else 0.74)
			var radius := 0.2 + 0.03 * float(k)
			_acorn(Vector3(along, 0.0, -0.05 if k == 0 else 0.1), radius, rng.randf_range(-0.5, 0.5), top - 0.05 - radius * 0.85)


func _log() -> void:
	var x0: float = Course.LOG["x0"]
	var x1: float = Course.LOG["x1"]
	var top: float = Course.LOG["top"]
	var material := ShaderMaterial.new()
	material.shader = BARK_SHADER
	material.set_shader_parameter(&"lying", 1.0)
	material.set_shader_parameter(&"moss_amount", 0.9)
	material.set_shader_parameter(&"furrows", 14.0)
	material.set_shader_parameter(&"length_scale", 0.6)
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = top
	cylinder.bottom_radius = top
	cylinder.height = x1 - x0
	cylinder.radial_segments = 40
	cylinder.rings = 2
	var log_body := MeshInstance3D.new()
	log_body.mesh = cylinder
	log_body.material_override = material
	log_body.rotation.z = PI * 0.5
	log_body.position = Vector3((x0 + x1) * 0.5, 0.0, 0.0)
	add_child(log_body)
	# A broken branch stub sticks out of its back.
	var stub := MeshInstance3D.new()
	var stub_mesh := CylinderMesh.new()
	stub_mesh.top_radius = 0.1
	stub_mesh.bottom_radius = 0.17
	stub_mesh.height = 0.7
	stub.mesh = stub_mesh
	stub.material_override = material
	stub.position = Vector3(x0 + 1.4, 0.4, -0.7)
	stub.rotation = Vector3(deg_to_rad(-62.0), 0.0, deg_to_rad(-12.0))
	add_child(stub)


## Big dark trunks, near and far: the nearer ones sit just behind the course and are blurred only a little, the far ones almost
## to nothing. They run well past the course in both directions, and none is nearer the lens than the plush.
func _trunks() -> void:
	for i in TRUNK_COUNT:
		var x := -16.0 + float(i) * 3.3 + rng.randf_range(-1.0, 1.0)
		var near := i % 3 == 0
		var z := rng.randf_range(-6.5, -3.6) if near else rng.randf_range(-16.0, -8.0)
		var radius := rng.randf_range(0.7, 1.1) if near else rng.randf_range(1.0, 1.7)
		var material := ShaderMaterial.new()
		material.shader = BARK_SHADER
		material.set_shader_parameter(&"seed_value", rng.randf())
		material.set_shader_parameter(&"moss_amount", rng.randf_range(0.3, 0.8))
		material.set_shader_parameter(&"furrows", rng.randf_range(10.0, 16.0))
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = radius * 0.78
		cylinder.bottom_radius = radius
		cylinder.height = 18.0
		cylinder.radial_segments = 28
		cylinder.rings = 3
		var trunk := MeshInstance3D.new()
		trunk.mesh = cylinder
		trunk.material_override = material
		trunk.position = Vector3(x, 9.0, z)
		trunk.rotation.z = rng.randf_range(-0.03, 0.03)
		add_child(trunk)
		# A swell of roots where it meets the floor.
		var root := MeshInstance3D.new()
		var root_mesh := SphereMesh.new()
		root_mesh.radius = radius * 1.25
		root_mesh.height = radius * 1.1
		root_mesh.radial_segments = 20
		root_mesh.rings = 8
		root.mesh = root_mesh
		root.material_override = material
		root.position = Vector3(x, 0.05, z)
		add_child(root)


## One acorn: a gold-brown nut with a pinecone-scaled cap, sitting on the floor (or half sunk into it).
func _acorn(at: Vector3, radius: float, turn: float, centre_y := NAN) -> void:
	var holder := Node3D.new()
	holder.position = Vector3(at.x, radius * 0.55 if is_nan(centre_y) else centre_y, at.z)
	holder.rotation.z = turn
	add_child(holder)
	var nut := MeshInstance3D.new()
	var nut_mesh := SphereMesh.new()
	nut_mesh.radius = radius
	nut_mesh.height = radius * 2.0
	nut_mesh.radial_segments = 24
	nut_mesh.rings = 12
	nut.mesh = nut_mesh
	nut.scale = Vector3(0.82, 1.0, 0.82)
	var nut_material := _standard(Color("#b9782e"), 0.55)
	nut_material.rim_enabled = true
	nut_material.rim = 0.4
	nut_material.rim_tint = 0.6
	nut.material_override = nut_material
	holder.add_child(nut)
	var cap := MeshInstance3D.new()
	var cap_mesh := SphereMesh.new()
	cap_mesh.radius = radius * 0.9
	cap_mesh.height = radius * 1.4
	cap_mesh.is_hemisphere = false
	cap_mesh.radial_segments = 24
	cap_mesh.rings = 10
	cap.mesh = cap_mesh
	var cap_material := ShaderMaterial.new()
	cap_material.shader = PINECONE_SHADER
	cap_material.set_shader_parameter(&"rows", 6.0)
	cap_material.set_shader_parameter(&"columns", 9.0)
	cap.material_override = cap_material
	cap.position = Vector3(0.0, radius * 0.78, 0.0)
	cap.scale = Vector3(0.9, 0.7, 0.9)
	holder.add_child(cap)


## Acorns lying about, small near the course and big in the back, none in front of the plush's path.
func _acorns() -> void:
	for i in 26:
		var x := rng.randf_range(-10.0, 42.0)
		var z := rng.randf_range(-3.4, -0.9)
		_acorn(Vector3(x, 0.0, z), rng.randf_range(0.12, 0.3), rng.randf_range(-0.8, 0.8))
	# A few tiny ones along the very front, below the plush's feet in the picture.
	for i in 8:
		_acorn(Vector3(rng.randf_range(-8.0, 40.0), 0.0, rng.randf_range(1.5, 2.2)), rng.randf_range(0.06, 0.1), rng.randf_range(-1.0, 1.0))


## Small mushrooms in the back, in muted tans and rusts. None is nearer than the enemies' lane.
func _mushrooms() -> void:
	var caps := [Color("#c58a4a"), Color("#a8532f"), Color("#d8b57a"), Color("#8e5b3c")]
	var cap_profile := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.95, 0.0), Vector2(1.0, 0.12), Vector2(0.85, 0.42), Vector2(0.5, 0.7), Vector2(0.0, 0.8)])
	var stem_profile := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.55, 0.0), Vector2(0.4, 0.5), Vector2(0.36, 1.0), Vector2(0.0, 1.0)])
	var cap_mesh := Lathe.mesh(cap_profile, 20, true)
	var stem_mesh := Lathe.mesh(stem_profile, 14, true)
	for i in 16:
		var at := Vector3(rng.randf_range(-8.0, 42.0), 0.0, rng.randf_range(-4.5, -1.3))
		var size := rng.randf_range(0.14, 0.26)
		var group := Node3D.new()
		group.position = at
		group.scale = Vector3.ONE * size
		var stem := MeshInstance3D.new()
		stem.mesh = stem_mesh
		stem.material_override = _standard(Color("#e6d2a8"), 0.7)
		var cap := MeshInstance3D.new()
		cap.mesh = cap_mesh
		cap.position = Vector3(0.0, 0.9, 0.0)
		cap.scale = Vector3(1.4, 1.0, 1.4)
		cap.material_override = _standard(caps[rng.randi() % caps.size()], 0.6)
		group.add_child(stem)
		group.add_child(cap)
		add_child(group)


## A few fallen twigs and a curl of bark, lying in the back.
func _twigs() -> void:
	var wood := _standard(Color("#4a2e18"), 0.9)
	for i in 14:
		var twig := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = rng.randf_range(0.02, 0.04)
		mesh.bottom_radius = mesh.top_radius * 1.3
		mesh.height = rng.randf_range(0.5, 1.3)
		twig.mesh = mesh
		twig.material_override = wood
		twig.position = Vector3(rng.randf_range(-10.0, 42.0), 0.04, rng.randf_range(-3.0, -0.9))
		twig.rotation = Vector3(0.0, rng.randf_range(0.0, PI), PI * 0.5)
		add_child(twig)


## Two flat sheets of golden haze near the ground. They are far wider than the course and fade out toward the camera.
func _haze() -> void:
	var specs := [[0.1, 0.5, 0.04, 0.2], [0.55, 0.32, 0.028, 0.16]]
	for spec: Array in specs:
		var material := ShaderMaterial.new()
		material.shader = HAZE_SHADER
		material.set_shader_parameter(&"density", spec[1])
		material.set_shader_parameter(&"speed", spec[2])
		material.set_shader_parameter(&"scale", spec[3])
		var sheet := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(160.0, 60.0)
		sheet.mesh = plane
		sheet.material_override = material
		sheet.position = Vector3(15.0, spec[0], -14.0)
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sheet)


## Shafts of low sun: tall soft bands of warm light behind the trunks, leaning with the sun, far behind the course.
func _shafts() -> void:
	for i in 12:
		var material := ShaderMaterial.new()
		material.shader = SHAFT_SHADER
		material.set_shader_parameter(&"seed_value", rng.randf() * 10.0)
		material.set_shader_parameter(&"strength", rng.randf_range(0.1, 0.22))
		var quad := MeshInstance3D.new()
		var plane := QuadMesh.new()
		plane.size = Vector2(rng.randf_range(1.4, 3.2), 16.0)
		quad.mesh = plane
		quad.material_override = material
		quad.position = Vector3(-14.0 + float(i) * 5.0 + rng.randf_range(-1.5, 1.5), 6.0, rng.randf_range(-13.0, -8.0))
		quad.rotation = Vector3(0.0, 0.0, deg_to_rad(18.0 + rng.randf_range(-4.0, 4.0)))
		quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(quad)


## Leaves drifting down behind the course. All of them are behind the plush's lane, so none passes between it and the lens.
func _falling_leaves() -> void:
	var material := ShaderMaterial.new()
	material.shader = FALLING_LEAF_SHADER
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.use_custom_data = true
	multi.mesh = quad
	multi.instance_count = FALLING_LEAVES
	var colours := [Color("#f0a22a"), Color("#e0701c"), Color("#c9402a"), Color("#e8c23a"), Color("#b5601e")]
	for i in FALLING_LEAVES:
		var at := Vector3(rng.randf_range(-12.0, 46.0), rng.randf_range(2.0, 5.0), rng.randf_range(-6.0, -1.0))
		var size := rng.randf_range(0.14, 0.3)
		multi.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), at))
		multi.set_instance_color(i, colours[rng.randi() % colours.size()])
		multi.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, rng.randf()))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.custom_aabb = AABB(Vector3(-20.0, -4.0, -12.0), Vector3(80.0, 14.0, 12.0))
	add_child(instance)


## Motes of dust in the sun: soft warm dots that wander on slow loops and glint, along the back of the course.
func _motes() -> void:
	var material := ShaderMaterial.new()
	material.shader = MOTE_SHADER
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.use_custom_data = true
	multi.mesh = quad
	multi.instance_count = MOTES
	for i in MOTES:
		var at := Vector3(rng.randf_range(-10.0, 44.0), rng.randf_range(0.3, 3.4), rng.randf_range(-7.0, -0.9))
		var size := rng.randf_range(0.05, 0.11)
		multi.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), at))
		multi.set_instance_color(i, Color(1.0, 0.86, 0.5).lerp(Color(1.0, 0.7, 0.35), rng.randf()))
		multi.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, rng.randf()))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.custom_aabb = AABB(Vector3(-14.0, -1.0, -10.0), Vector3(64.0, 8.0, 10.0))
	add_child(instance)
