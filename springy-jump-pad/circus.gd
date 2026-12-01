class_name Circus
extends Node3D
## The tent around the pad, side-on: striped canvas, a ring of sawdust, a curb, three tiers of empty seats, bunting, two warm
## spotlights with their beams, and the two wooden ledges. Everything is built from meshes and small shaders. The plush and the
## pad live in the plane z = 0; the camera looks into it from +z.

const CANVAS := preload("res://canvas.gdshader")
const WOOD := preload("res://wood.gdshader")
const SAWDUST := preload("res://sawdust.gdshader")
const CONE := preload("res://cone.gdshader")

const LOW_LEDGE_X0 := -8.5
const LOW_LEDGE_X1 := -1.55
const LOW_LEDGE_TOP := 1.15
const HIGH_LEDGE_X0 := 1.25
const HIGH_LEDGE_X1 := 6.0
const HIGH_LEDGE_TOP := 2.17
const LEDGE_HALF_DEPTH := 1.2
const WALL_Z := -12.0

var camera: Camera3D
var key: SpotLight3D
var rim: DirectionalLight3D
var fill: OmniLight3D
var rng := RandomNumberGenerator.new()


func build(parent: Node3D) -> void:
	rng.seed = 20261201
	parent.add_child(self)
	_environment()
	_lights()
	_floor()
	_curb_and_seats()
	_canvas()
	_poles_and_bunting()
	_ledges()
	_beams()
	_motes()


func _environment() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.36, 0.1, 0.12)
	sky_material.sky_horizon_color = Color(0.85, 0.55, 0.38)
	sky_material.ground_horizon_color = Color(0.7, 0.45, 0.3)
	sky_material.ground_bottom_color = Color(0.25, 0.14, 0.1)
	var sky := Sky.new()
	sky.sky_material = sky_material
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.1, 0.03, 0.04)
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.42
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 5.0
	env.ssao_enabled = true
	env.ssao_radius = 0.7
	env.ssao_intensity = 1.4
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true
	env.fog_light_color = Color(0.45, 0.2, 0.16)
	env.fog_density = 0.006
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	env.adjustment_contrast = 1.06
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	camera = Camera3D.new()
	camera.near = 0.5
	camera.far = 120.0
	add_child(camera)
	camera.current = true


func _lights() -> void:
	# The key: a warm spot from above and in front, over the pad and its ledges. It is the only light that casts shadows.
	key = SpotLight3D.new()
	key.light_color = Color(1.0, 0.8, 0.55)
	key.light_energy = 16.0
	key.spot_range = 40.0
	key.spot_angle = 20.0
	key.spot_angle_attenuation = 0.55
	key.shadow_enabled = true
	key.shadow_blur = 2.5
	key.light_angular_distance = 0.5
	key.light_specular = 0.6
	add_child(key)
	key.look_at_from_position(Vector3(-1.5, 15.0, 11.0), Vector3(0.4, 1.4, 0.0), Vector3.UP)
	# The rim: a gold light from behind and to one side, so the plush's edge and the drum's hoop catch it.
	rim = DirectionalLight3D.new()
	rim.light_color = Color(1.0, 0.72, 0.5)
	rim.light_energy = 1.4
	rim.light_specular = 1.2
	add_child(rim)
	rim.look_at_from_position(Vector3.ZERO, Vector3(0.55, -0.25, 1.0), Vector3.UP)
	# The fill rides with the camera (the tent's bounce), so no shadow hides the plush or the pad.
	fill = OmniLight3D.new()
	fill.light_color = Color(1.0, 0.86, 0.72)
	fill.light_energy = 0.55
	fill.omni_range = 40.0
	fill.omni_attenuation = 0.6
	fill.shadow_enabled = false
	camera.add_child(fill)
	fill.position = Vector3(0.0, 0.0, -4.0)


func _mesh(mesh: Mesh, material: Material, at: Vector3, shadow := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	m.position = at
	if not shadow:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func _shader(shader: Shader, parameters := {}) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	for key_name: StringName in parameters:
		material.set_shader_parameter(key_name, parameters[key_name])
	return material


func _floor() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(60.0, 40.0)
	var sawdust := _shader(SAWDUST)
	var floor_mesh := _mesh(plane, sawdust, Vector3(0.0, 0.0, 6.0), false)
	# The shader reads UV in metres.
	var arrays := plane.get_mesh_arrays()
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for i in uvs.size():
		uvs[i] = uvs[i] * Vector2(60.0, 40.0)
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	floor_mesh.mesh = mesh
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 40.0)
	shape.shape = box
	body.add_child(shape)
	body.position = Vector3(0.0, -0.5, 6.0)
	add_child(body)


func _curb_and_seats() -> void:
	# The ring's curb: a low striped wall behind the action.
	var curb := BoxMesh.new()
	curb.size = Vector3(40.0, 0.5, 0.6)
	_mesh(curb, _shader(CANVAS, {&"stripes": 60.0, &"size_y": 0.5}), Vector3(0.0, 0.25, -4.4))
	# Three tiers of seats climbing toward the canvas: a bench step, then a seat and a back for each place.
	var tiers := [[-6.2, 0.0], [-7.7, 0.62], [-9.2, 1.24], [-10.7, 1.86]]
	var step_material := StandardMaterial3D.new()
	step_material.albedo_color = Color(0.12, 0.05, 0.04)
	step_material.roughness = 0.8
	var seat_material := StandardMaterial3D.new()
	seat_material.albedo_color = Color(0.4, 0.04, 0.07)
	seat_material.roughness = 0.6
	var back_material := StandardMaterial3D.new()
	back_material.albedo_color = Color(0.22, 0.08, 0.05)
	back_material.roughness = 0.6
	var seat_mesh := Shapes.rounded_box(Vector3(0.82, 0.16, 0.75), 0.06, 3)
	var back_mesh := Shapes.rounded_box(Vector3(0.82, 0.62, 0.12), 0.05, 3)
	for tier: Array in tiers:
		var z: float = tier[0]
		var y: float = tier[1]
		var step := BoxMesh.new()
		step.size = Vector3(40.0, y + 0.45, 1.5)
		_mesh(step, step_material, Vector3(0.0, (y + 0.45) * 0.5 - 0.0, z), false)
		var places := []
		for k in 40:
			var x := -17.5 + float(k) * 0.9
			# A few seats are folded up and a few are missing: nobody is here.
			if rng.randf() < 0.1:
				continue
			places.append(x)
		for set_name in ["seat", "back"]:
			var multi := MultiMesh.new()
			multi.transform_format = MultiMesh.TRANSFORM_3D
			multi.mesh = seat_mesh if set_name == "seat" else back_mesh
			multi.instance_count = places.size()
			for i in places.size():
				var at := Vector3(places[i], y + 0.5, z + 0.1)
				if set_name == "back":
					at = Vector3(places[i], y + 0.95, z - 0.3)
				multi.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
			var instance := MultiMeshInstance3D.new()
			instance.multimesh = multi
			instance.material_override = seat_material if set_name == "seat" else back_material
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(instance)


## The canvas: a wide wall curving toward the camera at each end, with a dark skirt, and the sloping roof above it.
func _canvas() -> void:
	var radius := 17.0
	var centre_z := WALL_Z + radius
	var angle := deg_to_rad(66.0)
	var height := 16.0
	var cols := 96
	var rows := 8
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for r in rows + 1:
		for c in cols + 1:
			var f := float(c) / float(cols)
			var a := lerpf(-angle, angle, f)
			var y := height * float(r) / float(rows)
			vertices.append(Vector3(sin(a) * radius, y, centre_z - cos(a) * radius))
			normals.append(Vector3(-sin(a), 0.0, cos(a)))
			uvs.append(Vector2(f, float(r) / float(rows)))
	for r in rows:
		for c in cols:
			var i := r * (cols + 1) + c
			indices.append_array([i, i + 1, i + cols + 1, i + 1, i + cols + 2, i + cols + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_mesh(mesh, _shader(CANVAS, {&"stripes": 36.0, &"size_y": height, &"dim": 0.55}), Vector3.ZERO, false)


func _poles_and_bunting() -> void:
	var pole := CylinderMesh.new()
	pole.top_radius = 0.17
	pole.bottom_radius = 0.2
	pole.height = 14.0
	var pole_material := _shader(CANVAS, {&"stripes": 14.0, &"size_y": 14.0, &"rings": true, &"dim": 0.9})
	for x in [-9.0, 9.5]:
		_mesh(pole, pole_material, Vector3(x, 7.0, -3.2))
	# Bunting: three strings of pennants, each hanging in a curve between two points.
	var colours := [Color(0.86, 0.1, 0.12), Color(0.97, 0.9, 0.7), Color(0.98, 0.72, 0.2), Color(0.1, 0.62, 0.62)]
	var strings := [
		[Vector3(-9.0, 7.6, -3.2), Vector3(9.5, 8.0, -3.2), 1.1, 46],
		[Vector3(-9.0, 5.4, -3.2), Vector3(9.5, 5.8, -3.2), 0.9, 40],
		[Vector3(-14.0, 10.2, -9.0), Vector3(14.0, 10.6, -9.0), 1.6, 50],
	]
	var vertices := PackedVector3Array()
	var colour_array := PackedColorArray()
	var normals := PackedVector3Array()
	for s: Array in strings:
		var a: Vector3 = s[0]
		var b: Vector3 = s[1]
		var sag: float = s[2]
		var count: int = s[3]
		for k in count:
			var t0 := (float(k) + 0.1) / float(count)
			var t1 := (float(k) + 0.9) / float(count)
			var tm := (t0 + t1) * 0.5
			var p0 := _swag(a, b, sag, t0)
			var p1 := _swag(a, b, sag, t1)
			var pm := _swag(a, b, sag, tm) + Vector3(0.0, -0.62, 0.0)
			var colour: Color = colours[k % colours.size()]
			for p in [p0, p1, pm]:
				vertices.append(p)
				colour_array.append(colour)
				normals.append(Vector3(0.0, 0.0, 1.0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colour_array
	var flags := ArrayMesh.new()
	flags.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var flag_material := StandardMaterial3D.new()
	flag_material.vertex_color_use_as_albedo = true
	flag_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	flag_material.roughness = 0.9
	flag_material.emission_enabled = true
	flag_material.emission = Color(0.2, 0.1, 0.06)
	_mesh(flags, flag_material, Vector3.ZERO, false)


func _swag(a: Vector3, b: Vector3, sag: float, t: float) -> Vector3:
	var p := a.lerp(b, t)
	p.y -= sag * 4.0 * t * (1.0 - t)
	return p


## One ledge: a rounded block with its top as planks and its sides painted. The body stops the plush, and says which ledge it is.
func _ledge(x0: float, x1: float, top: float, thick: float, ledge_name: StringName, stripes: float) -> void:
	var size := Vector3(x1 - x0, thick, LEDGE_HALF_DEPTH * 2.0)
	var mesh := Shapes.rounded_box(size, 0.07, 5)
	var material := _shader(WOOD, {&"length_m": size.x, &"stripe_count": stripes})
	_mesh(mesh, material, Vector3((x0 + x1) * 0.5, top - thick * 0.5, 0.0))
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = Vector3((x0 + x1) * 0.5, top - thick * 0.5, 0.0)
	body.set_meta(&"ledge", ledge_name)
	add_child(body)


func _ledges() -> void:
	# The low ledge is a solid stage block; the high one is a platform on two posts.
	_ledge(LOW_LEDGE_X0, LOW_LEDGE_X1, LOW_LEDGE_TOP, LOW_LEDGE_TOP, &"low", 14.0)
	var post_material := _shader(WOOD, {&"stripe_count": 4.0})
	var post := Shapes.rounded_box(Vector3(0.4, HIGH_LEDGE_TOP - 0.7, 0.4), 0.06, 4)
	for x in [HIGH_LEDGE_X0 + 0.55, HIGH_LEDGE_X1 - 0.55]:
		_mesh(post, post_material, Vector3(x, (HIGH_LEDGE_TOP - 0.7) * 0.5, -0.3))
	_ledge(HIGH_LEDGE_X0, HIGH_LEDGE_X1, HIGH_LEDGE_TOP, 0.7, &"high", 12.0)
	_star_plaque(Vector3((HIGH_LEDGE_X0 + HIGH_LEDGE_X1) * 0.5, HIGH_LEDGE_TOP - 0.35, LEDGE_HALF_DEPTH + 0.012), 0.27)


## A flat gold star, facing the camera, as a plaque on the front of a ledge.
func _star_plaque(at: Vector3, radius: float) -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	vertices.append(Vector3.ZERO)
	for k in 11:
		var a := TAU * float(k) / 10.0 + PI * 0.5
		var r := radius if k % 2 == 0 else radius * 0.45
		vertices.append(Vector3(cos(a) * r, sin(a) * r, 0.0))
	var indices := PackedInt32Array()
	for k in 10:
		indices.append_array([0, 1 + k, 2 + k])
	for v in vertices:
		normals.append(Vector3.BACK)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("#f0b83c")
	gold.metallic = 0.6
	gold.roughness = 0.35
	gold.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh(mesh, gold, at, false)


## Two beams of spotlight haze, from lamps high in the roof, and the beams stay wholly behind the plush's plane so nothing hazy is ever between the lens and the plush, one over the pad and one over the high ledge.
func _beams() -> void:
	for target: Vector3 in [Vector3(-0.8, 0.0, -3.4), Vector3(3.4, 2.6, -3.4)]:
		var lamp := Vector3(target.x - 1.8, 13.0, -3.8)
		var length := lamp.distance_to(target)
		var cone := CylinderMesh.new()
		cone.top_radius = 0.25
		cone.bottom_radius = 1.9
		cone.height = length
		cone.radial_segments = 48
		cone.rings = 1
		cone.cap_top = false
		cone.cap_bottom = false
		var beam := MeshInstance3D.new()
		beam.mesh = cone
		beam.material_override = _shader(CONE, {&"strength": 0.2})
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(beam)
		beam.position = (lamp + target) * 0.5
		beam.basis = Basis(Quaternion(Vector3.UP, (lamp - target).normalized()))


## Dust drifting in the light: a slow cloud of motes that keeps moving while the game is held.
func _motes() -> void:
	var particles := GPUParticles3D.new()
	particles.process_mode = Node.PROCESS_MODE_ALWAYS
	particles.amount = 90
	particles.lifetime = 9.0
	particles.preprocess = 9.0
	particles.use_fixed_seed = true
	particles.seed = 4
	particles.fixed_fps = 60
	particles.local_coords = false
	particles.visibility_aabb = AABB(Vector3(-12.0, -1.0, -6.0), Vector3(24.0, 12.0, 10.0))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(9.0, 4.0, 2.2)
	process.direction = Vector3(0.2, 1.0, 0.0)
	process.spread = 60.0
	process.initial_velocity_min = 0.03
	process.initial_velocity_max = 0.12
	process.gravity = Vector3.ZERO
	process.turbulence_enabled = true
	process.turbulence_noise_strength = 0.18
	process.turbulence_noise_scale = 3.0
	process.scale_min = 0.3
	process.scale_max = 1.0
	particles.process_material = process
	var quad := QuadMesh.new()
	quad.size = Vector2(0.07, 0.07)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_texture = Effects.soft_dot()
	material.albedo_color = Color(1.0, 0.85, 0.55, 0.55)
	quad.material = material
	particles.draw_pass_1 = quad
	add_child(particles)
	particles.position = Vector3(0.5, 3.0, -0.8)
	particles.emitting = true
