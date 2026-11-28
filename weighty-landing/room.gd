class_name Room
extends Node3D
## The bedroom around the course: a dark blue wall with a window onto the night, one warm desk lamp
## over the drum, cool moonlight through the glass, and the camera. Everything is built from meshes
## and shaders. The lamp and the moon are the only two lights that cast shadows.

const WALLPAPER := preload("res://wallpaper.gdshader")
const NIGHT_SKY := preload("res://night_sky.gdshader")
const CURTAIN := preload("res://curtain.gdshader")
const WOOD := preload("res://wood.gdshader")
const TOY_BLOCK := preload("res://toy_block.gdshader")
const PICTURE := preload("res://picture.gdshader")
const LAMP_CONE := preload("res://lamp_cone.gdshader")

const WALL_Z := -2.68
const WINDOW_X0 := 0.9
const WINDOW_X1 := 4.9
const WINDOW_Y0 := 1.95
const WINDOW_Y1 := 5.55
const LAMP_SHADE_AT := Vector3(7.9, 3.55, -0.7)

var camera: Camera3D
var lamp: SpotLight3D
var moon: DirectionalLight3D
var fill: OmniLight3D


func build(parent: Node3D) -> void:
	parent.add_child(self)
	_environment()
	_camera_and_lights()
	_wall_and_window()
	_lamp()
	_motes()


func _environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.05, 0.05, 0.12)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.42, 0.38, 0.58)
	environment.ambient_light_energy = 1.0
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_white = 6.0
	environment.ssao_enabled = true
	environment.ssao_radius = 0.6
	environment.ssao_intensity = 1.6
	environment.glow_enabled = true
	environment.glow_intensity = 0.55
	environment.glow_bloom = 0.04
	environment.glow_hdr_threshold = 1.1
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	environment.adjustment_enabled = true
	environment.adjustment_saturation = 1.12
	environment.adjustment_contrast = 1.08
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _camera_and_lights() -> void:
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.size = 4.8
	camera.near = 0.1
	camera.far = 90.0
	add_child(camera)
	camera.current = true
	# The lamp: a warm spot straight down from its shade, a little towards the camera.
	lamp = SpotLight3D.new()
	lamp.light_color = Color(1.0, 0.72, 0.42)
	lamp.light_energy = 3.2
	lamp.spot_range = 16.0
	lamp.spot_angle = 58.0
	lamp.spot_angle_attenuation = 1.5
	lamp.spot_attenuation = 0.9
	lamp.shadow_enabled = true
	lamp.shadow_blur = 3.0
	lamp.light_angular_distance = 0.5
	lamp.light_specular = 0.2
	add_child(lamp)
	lamp.position = LAMP_SHADE_AT
	lamp.basis = Basis.looking_at(Vector3(0.0, -1.0, 0.18).normalized(), Vector3.RIGHT)
	# The moon, through the window: cool, from behind, left and above, with a shadow of the panes.
	moon = DirectionalLight3D.new()
	moon.light_color = Color(0.5, 0.64, 1.0)
	moon.light_energy = 2.0
	moon.shadow_enabled = true
	moon.shadow_blur = 1.2
	moon.light_angular_distance = 0.6
	moon.directional_shadow_max_distance = 45.0
	add_child(moon)
	moon.basis = Basis.looking_at(Vector3(0.55, -0.52, 0.85).normalized())
	# The lamp's bounce on the desk and plush, riding with the camera, so the plush keeps its warm
	# front light all along the course.
	fill = OmniLight3D.new()
	fill.light_color = Color(1.0, 0.72, 0.46)
	fill.light_energy = 0.6
	fill.omni_range = 9.0
	fill.omni_attenuation = 1.2
	fill.shadow_enabled = false
	camera.add_child(fill)
	fill.position = Vector3(0.0, 0.4, -16.0)
	# The lamp's glow on the wall behind it: a warm pool that falls off to dusk at the far edges.
	var pool := OmniLight3D.new()
	pool.light_color = Color(1.0, 0.74, 0.46)
	pool.light_energy = 3.0
	pool.omni_range = 11.0
	pool.omni_attenuation = 1.3
	pool.shadow_enabled = false
	add_child(pool)
	pool.position = LAMP_SHADE_AT + Vector3(0.0, 0.2, -1.2)


func _wall_and_window() -> void:
	var wall := _wallpaper_material()
	var x0 := -12.0
	var x1 := 30.0
	var y1 := 9.0
	var thick := 0.3
	var z := WALL_Z - thick * 0.5
	# Four slabs frame the window opening, so the moonlight comes through the hole and nowhere else.
	var parts := [
		[x0, WINDOW_X0, 0.0, y1],
		[WINDOW_X1, x1, 0.0, y1],
		[WINDOW_X0, WINDOW_X1, 0.0, WINDOW_Y0],
		[WINDOW_X0, WINDOW_X1, WINDOW_Y1, y1],
	]
	for part: Array in parts:
		var box := BoxMesh.new()
		box.size = Vector3(part[1] - part[0], part[3] - part[2], thick)
		var instance := _mesh(box, wall, Vector3((part[0] + part[1]) * 0.5, (part[2] + part[3]) * 0.5, z))
		add_child(instance)
	# The night outside.
	var sky := QuadMesh.new()
	sky.size = Vector2(30.0, 16.0)
	var sky_material := ShaderMaterial.new()
	sky_material.shader = NIGHT_SKY
	var outside := _mesh(sky, sky_material, Vector3(2.9, 4.0, WALL_Z - 6.0), false)
	add_child(outside)
	# The window frame: panes, a sill and a cross of bars, in white paint.
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.82, 0.84, 0.88)
	white.roughness = 0.5
	var width := WINDOW_X1 - WINDOW_X0
	var height := WINDOW_Y1 - WINDOW_Y0
	var cx := (WINDOW_X0 + WINDOW_X1) * 0.5
	var cy := (WINDOW_Y0 + WINDOW_Y1) * 0.5
	var bar := 0.11
	var depth := 0.22
	for spec: Array in [
		[Vector3(width + 0.3, bar * 1.4, depth), Vector3(cx, WINDOW_Y0 + bar * 0.2, WALL_Z + 0.02)],
		[Vector3(width + 0.3, bar * 1.2, depth), Vector3(cx, WINDOW_Y1 - bar * 0.4, WALL_Z + 0.02)],
		[Vector3(bar * 1.2, height, depth), Vector3(WINDOW_X0 + bar * 0.4, cy, WALL_Z + 0.02)],
		[Vector3(bar * 1.2, height, depth), Vector3(WINDOW_X1 - bar * 0.4, cy, WALL_Z + 0.02)],
		[Vector3(bar * 0.8, height, depth * 0.7), Vector3(cx, cy, WALL_Z + 0.02)],
		[Vector3(width, bar * 0.8, depth * 0.7), Vector3(cx, cy + 0.2, WALL_Z + 0.02)],
	]:
		add_child(_mesh(Shapes.rounded_box(spec[0], 0.025, 3), white, spec[1]))
	# The sill sticks out over the desk's back.
	add_child(_mesh(Shapes.rounded_box(Vector3(width + 0.7, 0.14, 0.55), 0.04, 3), white, Vector3(cx, WINDOW_Y0 - 0.07, WALL_Z + 0.22)))
	# Curtains: one gathered at each side.
	var left := _mesh(Shapes.rounded_box(Vector3(1.05, 4.7, 0.2), 0.05, 3), _curtain(Color(0.82, 0.52, 0.2)), Vector3(WINDOW_X0 - 0.15, 3.65, WALL_Z + 0.2))
	var right := _mesh(Shapes.rounded_box(Vector3(1.2, 4.7, 0.2), 0.05, 3), _curtain(Color(0.82, 0.52, 0.2)), Vector3(WINDOW_X1 + 0.2, 3.65, WALL_Z + 0.2))
	add_child(left)
	add_child(right)
	var rod := CylinderMesh.new()
	rod.top_radius = 0.045
	rod.bottom_radius = 0.045
	rod.height = width + 3.4
	var rod_node := _mesh(rod, _brass(), Vector3(cx, WINDOW_Y1 + 0.25, WALL_Z + 0.25))
	rod_node.rotation.z = PI * 0.5
	add_child(rod_node)


func _wallpaper_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = WALLPAPER
	return material


func _curtain(colour: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = CURTAIN
	material.set_shader_parameter(&"fabric", colour)
	return material


func _brass() -> StandardMaterial3D:
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.85, 0.62, 0.22)
	brass.metallic = 0.85
	brass.roughness = 0.3
	return brass


func _mesh(mesh: Mesh, material: Material, at: Vector3, shadow := true) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	if not shadow:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


## The gooseneck desk lamp: a round base at the back of the desk, two arms and a cone shade over
## the drum with a glowing bulb inside.
func _lamp() -> void:
	var enamel := StandardMaterial3D.new()
	enamel.albedo_color = Color(0.1, 0.42, 0.36)
	enamel.roughness = 0.28
	enamel.clearcoat = 0.8
	var base_at := Vector3(10.6, 0.0, -1.9)
	var elbow := Vector3(11.0, 2.7, -1.75)
	var base := CylinderMesh.new()
	base.top_radius = 0.55
	base.bottom_radius = 0.62
	base.height = 0.16
	add_child(_mesh(base, enamel, base_at + Vector3(0.0, 0.08, 0.0)))
	add_child(_arm(base_at + Vector3(0.0, 0.1, 0.0), elbow, 0.07, enamel))
	add_child(_arm(elbow, LAMP_SHADE_AT + Vector3(0.45, 0.3, -0.3), 0.065, enamel))
	var joint := SphereMesh.new()
	joint.radius = 0.12
	joint.height = 0.24
	add_child(_mesh(joint, enamel, elbow))
	var shade_node := Node3D.new()
	shade_node.position = LAMP_SHADE_AT + Vector3(0.0, 0.25, 0.0)
	shade_node.rotation.z = 0.0
	add_child(shade_node)
	var shade := CylinderMesh.new()
	shade.top_radius = 0.16
	shade.bottom_radius = 0.82
	shade.height = 0.7
	shade.radial_segments = 64
	shade.cap_top = true
	shade.cap_bottom = false
	var shade_material := enamel.duplicate() as StandardMaterial3D
	shade_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	shade_material.albedo_color = Color(0.95, 0.62, 0.3)
	shade_material.emission_enabled = true
	shade_material.emission = Color(1.0, 0.7, 0.34)
	shade_material.emission_energy_multiplier = 1.0
	shade_node.add_child(_mesh(shade, shade_material, Vector3.ZERO, false))
	# The glowing bulb inside, and a bright disc of light under the rim.
	var bulb := SphereMesh.new()
	bulb.radius = 0.24
	bulb.height = 0.48
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.85, 0.55)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.8, 0.45)
	glow.emission_energy_multiplier = 9.0
	shade_node.add_child(_mesh(bulb, glow, Vector3(0.0, -0.22, 0.0), false))
	# A soft cone of warm light from the shade down to the desk, on a flat quad behind the course.
	var cone := QuadMesh.new()
	cone.size = Vector2(6.0, LAMP_SHADE_AT.y - 0.05)
	var cone_material := ShaderMaterial.new()
	cone_material.shader = LAMP_CONE
	add_child(_mesh(cone, cone_material, Vector3(LAMP_SHADE_AT.x, (LAMP_SHADE_AT.y - 0.05) * 0.5, -1.0), false))


func _arm(from: Vector3, to: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = from.distance_to(to)
	var arm := _mesh(cylinder, material, (from + to) * 0.5)
	arm.basis = Basis.looking_at((to - from).normalized(), Vector3.FORWARD) * Basis.from_euler(Vector3(PI * 0.5, 0.0, 0.0))
	return arm


## Specks of dust drifting in the lamp's light, always moving, so no frame is ever still.
func _motes() -> void:
	var particles := GPUParticles3D.new()
	particles.amount = 70
	particles.lifetime = 9.0
	particles.preprocess = 9.0
	particles.local_coords = false
	particles.use_fixed_seed = true
	particles.seed = 3
	particles.visibility_aabb = AABB(Vector3(-6.0, -1.0, -4.0), Vector3(40.0, 8.0, 8.0))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(18.0, 2.2, 1.6)
	process.direction = Vector3(0.0, 1.0, 0.0)
	process.spread = 180.0
	process.initial_velocity_min = 0.03
	process.initial_velocity_max = 0.14
	process.gravity = Vector3(0.0, 0.0, 0.0)
	process.turbulence_enabled = true
	process.turbulence_noise_strength = 0.12
	process.turbulence_noise_scale = 3.0
	process.scale_min = 0.4
	process.scale_max = 1.0
	particles.process_material = process
	var quad := QuadMesh.new()
	quad.size = Vector2(0.045, 0.045)
	var mote := StandardMaterial3D.new()
	mote.albedo_texture = Effects.soft_dot()
	mote.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mote.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mote.albedo_color = Color(1.0, 0.9, 0.7, 0.8)
	quad.material = mote
	particles.draw_pass_1 = quad
	add_child(particles)
	particles.position = Vector3(7.0, 2.2, 0.0)
	particles.emitting = true


## Toys and things that fill the desk and the wall behind the course (nothing the plush touches).
func add_scene_dressing() -> void:
	_desk_clutter()
	_shelf()
	_pictures()
	_nightlight()


func _picture_material(kind: int, paper: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = PICTURE
	material.set_shader_parameter(&"kind", kind)
	material.set_shader_parameter(&"paper", paper)
	return material


## Two framed prints and their cream mounts.
func _pictures() -> void:
	var frame_wood := StandardMaterial3D.new()
	frame_wood.albedo_color = Color(0.5, 0.3, 0.14)
	frame_wood.roughness = 0.45
	var mount := StandardMaterial3D.new()
	mount.albedo_color = Color(0.85, 0.8, 0.68)
	mount.roughness = 0.8
	for spec: Array in [[6.0, 3.55, 1.5, 1.2, 0, Color(0.07, 0.13, 0.3)], [16.7, 3.45, 1.1, 1.3, 1, Color(0.1, 0.1, 0.26)], [-2.2, 3.3, 1.2, 1.5, 0, Color(0.06, 0.14, 0.28)]]:
		var at := Vector3(spec[0], spec[1], WALL_Z + 0.06)
		add_child(_mesh(Shapes.rounded_box(Vector3(spec[2] + 0.3, spec[3] + 0.3, 0.1), 0.03, 3), frame_wood, at))
		add_child(_mesh(Shapes.rounded_box(Vector3(spec[2] + 0.1, spec[3] + 0.1, 0.11), 0.02, 3), mount, at + Vector3(0.0, 0.0, 0.01)))
		var quad := QuadMesh.new()
		quad.size = Vector2(spec[2] - 0.12, spec[3] - 0.12)
		add_child(_mesh(quad, _picture_material(spec[4], spec[5]), at + Vector3(0.0, 0.0, 0.1), false))


## A moon-shaped nightlight on the wall, glowing warm, with a little light of its own.
func _nightlight() -> void:
	var at := Vector3(18.6, 3.7, WALL_Z + 0.08)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.9, 0.9)
	var material := _picture_material(2, Color(0, 0, 0))
	material.render_priority = 1
	add_child(_mesh(quad, material, at, false))
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.8, 0.45)
	glow.light_energy = 0.8
	glow.omni_range = 5.0
	glow.shadow_enabled = false
	glow.position = at + Vector3(0.0, 0.0, 0.7)
	add_child(glow)


func _desk_clutter() -> void:
	# A pencil cup at the back, pencils sticking out, and crayons on the desk.
	var cup := CylinderMesh.new()
	cup.top_radius = 0.34
	cup.bottom_radius = 0.3
	cup.height = 0.75
	var cup_material := StandardMaterial3D.new()
	cup_material.albedo_color = Color(0.7, 0.2, 0.16)
	cup_material.roughness = 0.3
	cup_material.clearcoat = 0.6
	add_child(_mesh(cup, cup_material, Vector3(-1.9, 0.375, -1.9)))
	var pencil := CylinderMesh.new()
	pencil.top_radius = 0.035
	pencil.bottom_radius = 0.035
	pencil.height = 1.1
	var colours := [Color(0.95, 0.75, 0.15), Color(0.2, 0.6, 0.85), Color(0.85, 0.25, 0.3), Color(0.35, 0.7, 0.35)]
	for i in 4:
		var material := StandardMaterial3D.new()
		material.albedo_color = colours[i]
		material.roughness = 0.4
		var node := _mesh(pencil, material, Vector3(-1.9 + (float(i) - 1.5) * 0.12, 0.9, -1.9))
		node.rotation.z = (float(i) - 1.5) * 0.22
		add_child(node)
	var crayon := CylinderMesh.new()
	crayon.top_radius = 0.07
	crayon.bottom_radius = 0.07
	crayon.height = 0.7
	for i in 3:
		var material := StandardMaterial3D.new()
		material.albedo_color = colours[(i + 1) % 4]
		material.roughness = 0.5
		var node := _mesh(crayon, material, Vector3(6.3 + 0.28 * float(i), 0.07, -1.5 + 0.12 * float(i)))
		node.rotation = Vector3(0.0, 0.5 + 0.3 * float(i), PI * 0.5)
		add_child(node)
	# A few more toy blocks stacked behind the course blocks, like a castle half built.
	for spec: Array in [[0.9, 0.5, -1.3, 1.0, 3], [1.9, 0.4, -1.6, 0.8, 2], [1.4, 1.25, -1.3, 0.8, 4], [6.8, 0.45, -1.7, 0.9, 0]]:
		var size: float = spec[3]
		var material := ShaderMaterial.new()
		material.shader = TOY_BLOCK
		material.set_shader_parameter(&"paint", Props.BLOCK_PAINT[spec[4]])
		material.set_shader_parameter(&"shape", spec[4])
		material.set_shader_parameter(&"seed", float(spec[4]) * 2.3 + 1.0)
		var node := _mesh(Shapes.rounded_box(Vector3.ONE * size, 0.08), material, Vector3(spec[0], spec[1], spec[2]))
		node.rotation.y = 0.15 * float(spec[4] - 2)
		add_child(node)


## A shelf on the wall over the books, with a rocket, a globe and a little bear.
func _shelf() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.55, 0.34, 0.17)
	wood.roughness = 0.4
	var y := 3.1
	var z := WALL_Z + 0.4
	add_child(_mesh(Shapes.rounded_box(Vector3(4.6, 0.12, 0.8), 0.035, 3), wood, Vector3(12.0, y, z)))
	# The rocket: a white body, a red nose cone and three fins.
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.9, 0.9, 0.92)
	white.roughness = 0.25
	white.clearcoat = 0.5
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.85, 0.15, 0.12)
	red.roughness = 0.3
	red.clearcoat = 0.5
	var body := CylinderMesh.new()
	body.top_radius = 0.2
	body.bottom_radius = 0.2
	body.height = 0.9
	add_child(_mesh(body, white, Vector3(10.6, y + 0.51, z)))
	var nose := CylinderMesh.new()
	nose.top_radius = 0.0
	nose.bottom_radius = 0.2
	nose.height = 0.4
	add_child(_mesh(nose, red, Vector3(10.6, y + 1.16, z)))
	for side in [-1.0, 1.0]:
		var fin := _mesh(Shapes.rounded_box(Vector3(0.24, 0.38, 0.05), 0.02, 3), red, Vector3(10.6 + side * 0.25, y + 0.3, z))
		fin.rotation.z = side * -0.35
		add_child(fin)
	# The globe on its stand.
	var globe := SphereMesh.new()
	globe.radius = 0.38
	globe.height = 0.76
	var ocean := StandardMaterial3D.new()
	ocean.albedo_color = Color(0.1, 0.38, 0.7)
	ocean.roughness = 0.3
	ocean.clearcoat = 0.7
	add_child(_mesh(globe, ocean, Vector3(12.0, y + 0.62, z)))
	var stand := CylinderMesh.new()
	stand.top_radius = 0.2
	stand.bottom_radius = 0.26
	stand.height = 0.18
	add_child(_mesh(stand, _brass(), Vector3(12.0, y + 0.15, z)))
	# A little bear, all spheres.
	var fur := StandardMaterial3D.new()
	fur.albedo_color = Color(0.72, 0.5, 0.3)
	fur.roughness = 0.95
	var bear := Vector3(13.4, y + 0.06, z)
	for part: Array in [[Vector3(0.0, 0.3, 0.0), 0.3], [Vector3(0.0, 0.76, 0.0), 0.24], [Vector3(-0.2, 0.96, 0.0), 0.1], [Vector3(0.2, 0.96, 0.0), 0.1], [Vector3(0.0, 0.7, 0.2), 0.1]]:
		var ball := SphereMesh.new()
		ball.radius = part[1]
		ball.height = part[1] * 2.0
		add_child(_mesh(ball, fur, bear + part[0]))
