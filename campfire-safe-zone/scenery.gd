class_name Scenery
extends Node3D
## The set: a night clearing in a pine forest. A ground with a trodden camp and a trail, a ring of stones with a fire in it, a log to sit
## on, and pines all round. Everything is built from primitives and a few shaders, from one seed, so every run is the same forest.
## This file is the place, not the lesson: the lesson is campfire.gd.

const SEED := 20261202
## The fire sits here. The camp is the clearing round it; its radius is the firelight's range (see Campfire.FIRE_RANGE).
const FIRE_AT := Vector3(-0.35, 0.0, 0.35)
const STONE_COUNT := 11
const STONE_RING := 0.5
## The log everyone sits on: where its middle is, which way it runs (degrees from +X towards +Z), how long and how thick.
const LOG_AT := Vector3(-0.9, 0.0, -0.75)
const LOG_YAW := -66.0
const LOG_LENGTH := 3.0
const LOG_RADIUS := 0.27
## Where the camera stands (the tall cut's), and how far a seated plush turns its face from the fire towards it, 0 to 1, so both its eyes
## show while its paws still point at the fire.
const CAMERA_AT := Vector3(-0.6, 1.2, 3.3)
const FACE_CAMERA := 0.55
## The two seats, as distances along the log from its middle: the camper's, and the one the traveller takes.
const SEAT_CAMPER := 0.45
const SEAT_TRAVELLER := -0.7
## Where the traveller starts, out in the fog, and where the trail from there reaches the camp.
const TRAVELLER_START := Vector3(-2.3, 0.0, -5.8)
const TRAIL_END := Vector3(-1.8, 0.0, -0.9)
## The pines stand in rings round the fire, near ones far apart and far ones close together, so that the fog thickens tree by tree as the eye
## goes out. A few slim young pines stand just inside the firelight's reach, where the air is clear.
const TREE_RINGS := [6.2, 7.8, 9.8, 12.2, 15.0, 19.0, 24.0, 30.0]
const YOUNG_PINES := [-35.0, -65.0, 15.0]
const YOUNG_PINE_AT := 4.3

var rng := RandomNumberGenerator.new()
## What the lesson drives: the flame particles' colour (so the flames follow the firelight) and the burning logs' glow.
var flame_materials: Array[StandardMaterial3D] = []
var log_material := ShaderMaterial.new()
var coal_material := StandardMaterial3D.new()


func build() -> void:
	rng.seed = SEED
	_ground()
	_trees()
	_bushes()
	_stones()
	_seat_log()
	_fire()


## Where a seat on the log is, and which way a plush sitting there faces (the fire, in radians about Y).
static func seat_position(along: float) -> Vector3:
	var axis := Vector3(cos(deg_to_rad(LOG_YAW)), 0.0, sin(deg_to_rad(LOG_YAW)))
	return LOG_AT + axis * along + Vector3(0.0, LOG_RADIUS * 2.0, 0.0)


static func seat_yaw(along: float) -> float:
	var to_fire := FIRE_AT - seat_position(along)
	var to_camera := CAMERA_AT - seat_position(along)
	return lerp_angle(atan2(to_fire.x, to_fire.z), atan2(to_camera.x, to_camera.z), FACE_CAMERA)


func plain(colour: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	return m


func shader_material(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	return m


func _ground() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(90.0, 90.0)
	var ground := MeshInstance3D.new()
	ground.mesh = plane
	var m := shader_material("res://ground.gdshader")
	m.set_shader_parameter(&"camp_at", FIRE_AT)
	m.set_shader_parameter(&"trail_from", TRAVELLER_START * 1.9)
	m.set_shader_parameter(&"trail_to", TRAIL_END)
	ground.material_override = m
	add_child(ground)


## How close a point is to the trail the traveller walks, so no tree stands on it.
func _near_trail(p: Vector3) -> bool:
	var a := TRAVELLER_START * 2.2
	var b := TRAIL_END
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.dot(ab), 0.0, 1.0)
	return p.distance_to(a + ab * t) < 1.7


func _pine_mesh(height: float, radius: float, tiers: int) -> ArrayMesh:
	var surface := SurfaceTool.new()
	for k in tiers:
		var f := float(k) / float(tiers)
		var tier_height := height * 0.78 / float(tiers) * 2.1
		var base := height * 0.22 + height * 0.7 * f
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = radius * (1.0 - f * 0.86) + 0.12
		cone.height = tier_height
		cone.radial_segments = 14
		cone.rings = 1
		cone.cap_bottom = false
		var turn := rng.randf() * TAU
		var xform := Transform3D(Basis(Vector3.UP, turn), Vector3(0.0, base + tier_height * 0.5, 0.0))
		surface.append_from(cone, 0, xform)
	return surface.commit()


func _trees() -> void:
	var needles := shader_material("res://pine.gdshader")
	var bark := shader_material("res://bark.gdshader")
	bark.set_shader_parameter(&"wood", Color(0.1, 0.07, 0.05))
	bark.set_shader_parameter(&"ridges", 9.0)
	var variants: Array[ArrayMesh] = []
	for v in 4:
		variants.append(_pine_mesh(rng.randf_range(6.5, 10.5), rng.randf_range(1.3, 1.9), 5 + v % 3))
	for degrees: float in YOUNG_PINES:
		var a := deg_to_rad(degrees)
		_pine(FIRE_AT + Vector3(cos(a), 0.0, sin(a)) * YOUNG_PINE_AT, rng.randf() * TAU, 0.5, variants[rng.randi() % variants.size()], needles, bark)
	var placed: Array[Vector3] = []
	for ring: float in TREE_RINGS:
		var gap := 2.6 + ring * 0.1
		var step := gap / ring
		var angle := rng.randf() * TAU
		while angle < TAU + 0.0:
			angle += step * rng.randf_range(0.8, 1.2)
			var radius := ring + rng.randf_range(-0.5, 0.5)
			var p := FIRE_AT + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
			if p.z > 2.5 or _near_trail(p):
				continue
			var too_close := false
			for q in placed:
				if q.distance_to(p) < 2.3:
					too_close = true
					break
			if too_close:
				continue
			placed.append(p)
			_pine(p, rng.randf() * TAU, rng.randf_range(0.85, 1.25), variants[rng.randi() % variants.size()], needles, bark)


func _pine(at: Vector3, turn: float, size: float, canopy_mesh: ArrayMesh, needles: Material, bark: Material) -> void:
	var tree := Node3D.new()
	tree.position = at
	tree.rotation.y = turn
	tree.scale = Vector3(size, size * rng.randf_range(0.95, 1.2), size)
	var canopy := MeshInstance3D.new()
	canopy.mesh = canopy_mesh
	canopy.material_override = needles
	tree.add_child(canopy)
	var trunk := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.height = 6.5
	cylinder.top_radius = 0.07
	cylinder.bottom_radius = 0.25
	cylinder.radial_segments = 9
	cylinder.rings = 1
	trunk.mesh = cylinder
	trunk.position = Vector3(0.0, 3.25, 0.0)
	trunk.material_override = bark
	tree.add_child(trunk)
	add_child(tree)


## Low bushes and a few boulders round the camp's edge, so the clearing has an edge to it and the fog has something to wrap.
func _bushes() -> void:
	var needles := shader_material("res://pine.gdshader")
	var rock := shader_material("res://stone.gdshader")
	rock.set_shader_parameter(&"base", Color(0.2, 0.21, 0.24))
	for i in 18:
		var angle := rng.randf() * TAU
		var radius := rng.randf_range(3.4, 5.6)
		var p := FIRE_AT + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		if p.z > 1.8 or _near_trail(p):
			continue
		var bush := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 1.0
		sphere.height = 2.0
		sphere.radial_segments = 20
		sphere.rings = 10
		bush.mesh = sphere
		var size := rng.randf_range(0.35, 0.7)
		bush.scale = Vector3(size * 1.3, size * 0.8, size * 1.3)
		bush.position = p + Vector3(0.0, size * 0.45, 0.0)
		bush.material_override = needles
		add_child(bush)
	for i in 7:
		var angle := rng.randf() * TAU
		var radius := rng.randf_range(3.6, 6.2)
		var p := FIRE_AT + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		if p.z > 1.8 or _near_trail(p):
			continue
		var boulder := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 1.0
		sphere.height = 2.0
		sphere.radial_segments = 24
		sphere.rings = 12
		boulder.mesh = sphere
		var size := rng.randf_range(0.3, 0.7)
		boulder.scale = Vector3(size * 1.2, size * 0.7, size)
		boulder.rotation.y = rng.randf() * TAU
		boulder.position = p + Vector3(0.0, size * 0.3, 0.0)
		boulder.material_override = rock
		add_child(boulder)


func _stones() -> void:
	for i in STONE_COUNT:
		var angle := TAU * float(i) / float(STONE_COUNT) + rng.randf_range(-0.12, 0.12)
		var stone := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 1.0
		sphere.height = 2.0
		sphere.radial_segments = 28
		sphere.rings = 14
		stone.mesh = sphere
		var size := rng.randf_range(0.11, 0.16)
		stone.scale = Vector3(size * 1.15, size * 0.78, size)
		stone.rotation.y = rng.randf() * TAU
		stone.position = FIRE_AT + Vector3(cos(angle) * STONE_RING, size * 0.55, sin(angle) * STONE_RING)
		var m := shader_material("res://stone.gdshader")
		m.set_shader_parameter(&"seed", float(i) * 3.7)
		m.set_shader_parameter(&"base", Color(0.3, 0.3, 0.33).lerp(Color(0.34, 0.31, 0.29), rng.randf()))
		stone.material_override = m
		add_child(stone)


func _seat_log() -> void:
	var cylinder := CylinderMesh.new()
	cylinder.height = LOG_LENGTH
	cylinder.top_radius = LOG_RADIUS
	cylinder.bottom_radius = LOG_RADIUS * 1.04
	cylinder.radial_segments = 32
	cylinder.rings = 8
	var seat := MeshInstance3D.new()
	seat.mesh = cylinder
	var m := shader_material("res://bark.gdshader")
	m.set_shader_parameter(&"wood", Color(0.2, 0.125, 0.075))
	m.set_shader_parameter(&"ridges", 16.0)
	m.set_shader_parameter(&"moss_amount", 0.7)
	seat.material_override = m
	# The cylinder stands on its end; lay it along +X, turn it to run along the log's axis and lift it onto the ground.
	var basis := Basis(Vector3.UP, -deg_to_rad(LOG_YAW)) * Basis(Vector3.BACK, deg_to_rad(90.0))
	seat.transform = Transform3D(basis, LOG_AT + Vector3(0.0, LOG_RADIUS, 0.0))
	add_child(seat)


## The fire: three charred logs leaning together on a bed of coals, a core of bright flame, a body of orange, a few tall licks and embers
## drifting up. Every particle system is seeded and has no turbulence, so the flames repeat exactly.
func _fire() -> void:
	log_material.shader = load("res://bark.gdshader")
	log_material.set_shader_parameter(&"wood", Color(0.12, 0.08, 0.05))
	log_material.set_shader_parameter(&"ridges", 7.0)
	log_material.set_shader_parameter(&"char_amount", 1.0)
	log_material.set_shader_parameter(&"glow", 0.45)
	for i in 4:
		var stick := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.height = 0.78
		cylinder.top_radius = 0.075
		cylinder.bottom_radius = 0.095
		cylinder.radial_segments = 14
		cylinder.rings = 3
		stick.mesh = cylinder
		stick.material_override = log_material
		# Each log leans in from its own side of the pile, its foot out on the ground and its tip towards the middle.
		var heading := TAU * float(i) / 4.0 + 0.4
		var lean := deg_to_rad(58.0)
		var along := Vector3(-cos(heading) * sin(lean), cos(lean), -sin(heading) * sin(lean))
		var middle := FIRE_AT + Vector3(cos(heading) * 0.17, 0.2, sin(heading) * 0.17)
		stick.transform = Transform3D(Basis(Quaternion(Vector3.UP, along)), middle)
		add_child(stick)
	var coals := MeshInstance3D.new()
	var disc := SphereMesh.new()
	disc.radius = 0.42
	disc.height = 0.18
	disc.radial_segments = 28
	disc.rings = 6
	coals.mesh = disc
	coal_material.albedo_color = Color(0.06, 0.03, 0.02)
	coal_material.emission_enabled = true
	coal_material.emission = Color(1.0, 0.33, 0.06)
	coal_material.emission_energy_multiplier = 1.2
	coal_material.roughness = 1.0
	coals.material_override = coal_material
	coals.position = FIRE_AT + Vector3(0.0, 0.04, 0.0)
	add_child(coals)
	var glow := _glow_texture()
	# The core: small and bright. The body: bigger and orange. The licks: a few tall, thin tongues. Then embers.
	_emitter(glow, 16, 0.7, 0.26, 0.4, 0.5, 0.85, 9.0, 0.08, [[0.0, Color(1.0, 0.9, 0.5, 0.0)], [0.12, Color(1.0, 0.82, 0.4, 0.5)], [0.6, Color(1.0, 0.5, 0.12, 0.25)], [1.0, Color(0.8, 0.2, 0.04, 0.0)]], 1)
	_emitter(glow, 26, 0.95, 0.36, 0.6, 0.45, 0.85, 12.0, 0.14, [[0.0, Color(1.0, 0.5, 0.1, 0.0)], [0.15, Color(1.0, 0.42, 0.08, 0.38)], [0.6, Color(0.95, 0.26, 0.05, 0.2)], [1.0, Color(0.5, 0.08, 0.02, 0.0)]], 2)
	_emitter(glow, 8, 1.2, 0.16, 0.26, 0.7, 1.2, 6.0, 0.06, [[0.0, Color(1.0, 0.7, 0.25, 0.0)], [0.2, Color(1.0, 0.62, 0.18, 0.45)], [1.0, Color(0.9, 0.25, 0.05, 0.0)]], 3)
	_emitter(glow, 18, 3.4, 0.014, 0.026, 0.25, 0.55, 22.0, 0.15, [[0.0, Color(1.0, 0.7, 0.3, 0.0)], [0.1, Color(1.0, 0.72, 0.3, 0.9)], [0.7, Color(1.0, 0.4, 0.08, 0.6)], [1.0, Color(0.7, 0.12, 0.02, 0.0)]], 4, true)


func set_flame_level(level: float) -> void:
	for m in flame_materials:
		m.albedo_color = Color(level, level, level, 1.0)
	coal_material.emission_energy_multiplier = 1.2 * level


func _glow_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.3, 0.65, 1.0])
	gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.62), Color(1, 1, 1, 0.15), Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 128
	texture.height = 128
	return texture


## One soft additive particle system at the fire. `ramp` is [[position, colour], ...] over a particle's life.
func _emitter(glow: Texture2D, amount: int, lifetime: float, size_min: float, size_max: float, speed_min: float, speed_max: float,
		spread: float, radius: float, ramp: Array, seed_offset: int, embers := false) -> void:
	var particles := GPUParticles3D.new()
	particles.amount = amount
	particles.lifetime = lifetime
	particles.preprocess = lifetime * 1.5
	particles.fixed_fps = 60
	particles.use_fixed_seed = true
	particles.seed = SEED + seed_offset
	particles.visibility_aabb = AABB(Vector3(-1.5, -0.5, -1.5), Vector3(3.0, 5.0, 3.0))
	particles.position = FIRE_AT + Vector3(0.0, 0.12, 0.0)
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = radius
	process.direction = Vector3.UP
	process.spread = spread
	process.initial_velocity_min = speed_min
	process.initial_velocity_max = speed_max
	process.gravity = Vector3(0.0, 0.05 if not embers else 0.15, 0.0)
	process.scale_min = size_min
	process.scale_max = size_max
	var life_scale := Curve.new()
	life_scale.add_point(Vector2(0.0, 0.55))
	life_scale.add_point(Vector2(0.25, 1.0))
	life_scale.add_point(Vector2(1.0, 0.25))
	var curve := CurveTexture.new()
	curve.curve = life_scale
	process.scale_curve = curve
	var gradient := Gradient.new()
	var offsets := PackedFloat32Array()
	var colours := PackedColorArray()
	for stop in ramp:
		offsets.append(stop[0])
		colours.append(stop[1])
	gradient.offsets = offsets
	gradient.colors = colours
	var colour_ramp := GradientTexture1D.new()
	colour_ramp.gradient = gradient
	process.color_ramp = colour_ramp
	particles.process_material = process
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.5 if not embers else 1.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.particles_anim_h_frames = 1
	m.particles_anim_v_frames = 1
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = glow
	m.disable_fog = true
	m.no_depth_test = false
	quad.material = m
	particles.draw_pass_1 = quad
	flame_materials.append(m)
	add_child(particles)
