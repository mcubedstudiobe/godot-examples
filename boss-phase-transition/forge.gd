class_name Forge
extends Node3D
## The volcanic forge: a round basalt floor ringed by lava channels, with basalt columns at its rim, braziers, hanging
## chains and two anvils, under an ember sky with a far volcano. Built from code with a seeded random generator, so
## it is the same forge every run. The lava is the rim and accent light; a warm key from the front and a cool fill keep
## both faces readable.

const SEED := 20261201
const BASALT := preload("res://basalt.gdshader")
const LAVA := preload("res://lava.gdshader")
const FLAME := preload("res://flame.gdshader")
const SKY := preload("res://sky.gdshader")

## The floor's radius and the lava channel's outer radius, in metres.
const FLOOR_RADIUS := 9.4
const LAVA_RADIUS := 12.5
const BRAZIER_ANGLES := [-3.0, -2.45, -1.9, -1.25, -0.7]
const BRAZIER_RADIUS := 5.6

var rng := RandomNumberGenerator.new()
var key := DirectionalLight3D.new()
var fill := DirectionalLight3D.new()
var rim := DirectionalLight3D.new()
## A red light that follows the boss and rises with its anger.
var boss_light := OmniLight3D.new()
var floor_body := StaticBody3D.new()
var flames: Array[Node3D] = []
var flame_lights: Array[OmniLight3D] = []
var clock := 0.0


func build() -> void:
	rng.seed = SEED
	_environment()
	_lights()
	_floor()
	_lava()
	_columns()
	_braziers()
	_gantry()
	_anvils()
	_rocks()
	_embers()


func _process(delta: float) -> void:
	clock += delta
	for i in flame_lights.size():
		flame_lights[i].light_energy = 2.2 + 0.5 * sin(clock * 9.0 + float(i) * 2.3) + 0.3 * sin(clock * 15.0 + float(i))


func _environment() -> void:
	var sky_material := ShaderMaterial.new()
	sky_material.shader = SKY
	var sky := Sky.new()
	sky.sky_material = sky_material
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.3, 0.38)
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.tonemap_white = 5.0
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.15
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true
	env.fog_light_color = Color("#4a1f1a")
	env.fog_density = 0.014
	env.fog_sky_affect = 0.4
	env.fog_aerial_perspective = 0.4
	env.fog_height = 0.0
	env.fog_height_density = 0.06
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.05
	env.adjustment_saturation = 1.1
	var holder := WorldEnvironment.new()
	holder.environment = env
	add_child(holder)


## The key is a warm light from the camera's side that lights the faces; the fill is a cool light from the other
## side that keeps the shadow side readable; the rim is the furnace behind the fighters, which outlines them.
func _lights() -> void:
	key.light_color = Color(1.0, 0.8, 0.6)
	key.light_energy = 2.0
	key.light_specular = 0.8
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	key.directional_shadow_max_distance = 16.0
	key.light_angular_distance = 1.2
	add_child(key)
	key.look_at_from_position(Vector3.ZERO, Vector3(-0.35, -0.55, -0.75), Vector3.UP)
	fill.light_color = Color(0.55, 0.7, 1.0)
	fill.light_energy = 0.85
	fill.shadow_enabled = false
	add_child(fill)
	fill.look_at_from_position(Vector3.ZERO, Vector3(0.65, -0.3, -0.7), Vector3.UP)
	rim.light_color = Color(1.0, 0.45, 0.2)
	rim.light_energy = 1.6
	rim.shadow_enabled = false
	add_child(rim)
	rim.look_at_from_position(Vector3.ZERO, Vector3(0.1, -0.2, 0.95), Vector3.UP)
	boss_light.light_color = Color(1.0, 0.18, 0.08)
	boss_light.light_energy = 0.0
	boss_light.omni_range = 5.0
	boss_light.shadow_enabled = false


func _floor() -> void:
	var disc := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = FLOOR_RADIUS
	cylinder.bottom_radius = FLOOR_RADIUS + 0.2
	cylinder.height = 0.5
	cylinder.radial_segments = 96
	cylinder.rings = 1
	disc.mesh = cylinder
	var material := ShaderMaterial.new()
	material.shader = BASALT
	disc.material_override = material
	disc.position = Vector3(0.0, -0.25, 0.0)
	add_child(disc)
	add_child(floor_body)
	var collider := CollisionShape3D.new()
	var slab := CylinderShape3D.new()
	slab.radius = FLOOR_RADIUS + 3.0
	slab.height = 0.5
	collider.shape = slab
	collider.position = Vector3(0.0, -0.25, 0.0)
	floor_body.add_child(collider)


## Lava fills the channel round the floor: a flat ring under the floor's rim, bright and unlit.
func _lava() -> void:
	var lava := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * LAVA_RADIUS * 2.6
	lava.mesh = plane
	var material := ShaderMaterial.new()
	material.shader = LAVA
	lava.material_override = material
	lava.position = Vector3(0.0, -0.32, 0.0)
	lava.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lava)
	# The outer bank, dark rock, so the lava is a channel and not an ocean.
	var bank := MeshInstance3D.new()
	var wall := CylinderMesh.new()
	wall.top_radius = LAVA_RADIUS + 3.5
	wall.bottom_radius = LAVA_RADIUS + 5.0
	wall.height = 2.2
	wall.radial_segments = 64
	wall.rings = 1
	bank.mesh = wall
	var rock := StandardMaterial3D.new()
	rock.albedo_color = Color(0.05, 0.04, 0.045)
	rock.roughness = 0.95
	rock.cull_mode = BaseMaterial3D.CULL_FRONT
	bank.material_override = rock
	bank.position = Vector3(0.0, 0.7, 0.0)
	bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bank)
	# Lava light: a few low orange lights over the channel give the rim and the accent.
	for i in 6:
		var a := TAU * (float(i) + 0.5) / 6.0
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.4, 0.12)
		light.light_energy = 1.8
		light.omni_range = 7.0
		light.shadow_enabled = false
		light.position = Vector3(cos(a) * (FLOOR_RADIUS + 1.2), 0.5, sin(a) * (FLOOR_RADIUS + 1.2))
		add_child(light)


## Basalt columns round the rim: hexagonal posts of different heights, standing between the floor and the lava.
func _columns() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.07, 0.062, 0.068)
	material.roughness = 0.8
	material.rim_enabled = true
	material.rim = 0.4
	material.rim_tint = 0.2
	var count := 44
	for i in count:
		var a := TAU * float(i) / count + rng.randf_range(-0.03, 0.03)
		var column := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		var height := rng.randf_range(0.2, 0.95)
		mesh.top_radius = 0.34
		mesh.bottom_radius = 0.36
		mesh.height = height
		mesh.radial_segments = 6
		mesh.rings = 1
		column.mesh = mesh
		column.material_override = material
		column.position = Vector3(cos(a) * (FLOOR_RADIUS + 0.15), height * 0.5 - 0.3, sin(a) * (FLOOR_RADIUS + 0.15))
		column.rotation.y = rng.randf() * TAU
		add_child(column)


## Braziers on iron stands at the back and sides of the floor: a bowl of coals and a tongue of flame, each lighting
## its surroundings with a flicker.
func _braziers() -> void:
	var iron := Gear.gloss(Color("#1d1b22"), 0.5, 0.3, 0.7)
	var coals := StandardMaterial3D.new()
	coals.albedo_color = Color(0.1, 0.02, 0.01)
	coals.emission_enabled = true
	coals.emission = Color(1.0, 0.32, 0.06)
	coals.emission_energy_multiplier = 2.0
	var flame_material := ShaderMaterial.new()
	flame_material.shader = FLAME
	for angle: float in BRAZIER_ANGLES:
		var at := Vector3(cos(angle) * BRAZIER_RADIUS, 0.0, sin(angle) * BRAZIER_RADIUS)
		var stand := Node3D.new()
		stand.position = at
		add_child(stand)
		var post := Gear.part(stand, Lathe.revolve(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.22, 0.0), Vector2(0.14, 0.12), Vector2(0.07, 0.5), Vector2(0.08, 1.0), Vector2(0.26, 1.18), Vector2(0.4, 1.4), Vector2(0.42, 1.52), Vector2(0.36, 1.5), Vector2(0.0, 1.35)]), 28), iron, Vector3.ZERO)
		post.name = "Stand"
		var coal := Gear.part(stand, Gear.sphere(0.36, 0.5), coals, Vector3(0.0, 1.48, 0.0), Vector3.ZERO, false)
		coal.name = "Coals"
		var flame := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(1.1, 1.7)
		flame.mesh = quad
		var copy := flame_material.duplicate() as ShaderMaterial
		copy.set_shader_parameter(&"seed", rng.randf() * 10.0)
		flame.material_override = copy
		flame.position = Vector3(0.0, 2.25, 0.0)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stand.add_child(flame)
		flames.append(flame)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.55, 0.2)
		light.light_energy = 2.2
		light.omni_range = 6.5
		light.shadow_enabled = false
		light.position = Vector3(0.0, 1.9, 0.0)
		stand.add_child(light)
		flame_lights.append(light)


## Two iron posts at the back with a beam across them, and chains with hooks hanging from it over the floor.
func _gantry() -> void:
	var iron := Gear.gloss(Color("#201e26"), 0.55, 0.2, 0.7)
	for side in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.45, 8.0, 0.45)
		post.mesh = box
		post.material_override = iron
		post.position = Vector3(side * 6.4, 3.8, -6.2)
		add_child(post)
	var beam := MeshInstance3D.new()
	var bar := BoxMesh.new()
	bar.size = Vector3(13.4, 0.5, 0.5)
	beam.mesh = bar
	beam.material_override = iron
	beam.position = Vector3(0.0, 7.6, -6.2)
	add_child(beam)
	var link_material := Gear.gloss(Color("#2a2830"), 0.4, 0.3, 0.8)
	for x: float in [-4.6, -2.2, 1.7, 4.4]:
		var length := rng.randf_range(3.2, 4.6)
		var links := int(length / 0.2)
		for j in links:
			var link := MeshInstance3D.new()
			var ring := TorusMesh.new()
			ring.inner_radius = 0.045
			ring.outer_radius = 0.085
			ring.rings = 14
			ring.ring_segments = 8
			link.mesh = ring
			link.material_override = link_material
			link.position = Vector3(x, 7.35 - float(j) * 0.19, -5.4 + 0.0)
			link.rotation_degrees = Vector3(90.0 if j % 2 == 0 else 0.0, 0.0, 0.0 if j % 2 == 0 else 90.0)
			link.scale = Vector3(1.0, 1.35, 1.0)
			add_child(link)
		var hook := Gear.part(self, Gear.sphere(0.13, 1.0), link_material, Vector3(x, 7.35 - float(links) * 0.19 - 0.05, -5.4))
		hook.scale = Vector3(1.0, 1.4, 1.0)


## Two anvils on the floor behind the fighters, one still glowing along its top.
func _anvils() -> void:
	var iron := Gear.gloss(Color("#26242c"), 0.4, 0.4, 0.8)
	var hot := StandardMaterial3D.new()
	hot.albedo_color = Color(0.15, 0.04, 0.02)
	hot.emission_enabled = true
	hot.emission = Color(1.0, 0.4, 0.08)
	hot.emission_energy_multiplier = 1.2
	for spec in [[Vector3(-3.7, 0.0, -2.9), 28.0, false], [Vector3(4.2, 0.0, -3.4), -35.0, true]]:
		var anvil := Node3D.new()
		anvil.position = spec[0]
		anvil.rotation_degrees.y = spec[1]
		add_child(anvil)
		Gear.part(anvil, Gear.box(Vector3(0.7, 0.28, 0.5)), iron, Vector3(0.0, 0.14, 0.0))
		Gear.part(anvil, Gear.box(Vector3(0.36, 0.34, 0.34)), iron, Vector3(0.0, 0.42, 0.0))
		var top := Gear.part(anvil, Gear.box(Vector3(1.05, 0.2, 0.46)), hot if spec[2] else iron, Vector3(0.0, 0.69, 0.0))
		top.name = "Top"
		Gear.part(anvil, Gear.sphere(0.2, 1.0), iron, Vector3(0.6, 0.69, 0.0)).scale = Vector3(1.3, 0.6, 0.9)


## Dark rock spires standing in the lava far behind, to give the sky an edge and the scene some depth.
func _rocks() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.045, 0.035, 0.04)
	material.roughness = 1.0
	for i in 26:
		var a := rng.randf_range(-PI * 0.95, -PI * 0.05)
		var d := rng.randf_range(13.0, 24.0)
		var spire := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		var h := rng.randf_range(2.0, 8.0)
		cone.top_radius = 0.1
		cone.bottom_radius = rng.randf_range(0.8, 2.0)
		cone.height = h
		cone.radial_segments = 7
		cone.rings = 1
		spire.mesh = cone
		spire.material_override = material
		spire.position = Vector3(cos(a) * d, h * 0.5 - 0.5, sin(a) * d)
		spire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(spire)


## Embers: warm sparks that drift up from the lava all round, seeded so they are the same every run.
func _embers() -> void:
	var sparks := GPUParticles3D.new()
	sparks.amount = 180
	sparks.lifetime = 7.0
	sparks.preprocess = 7.0
	sparks.use_fixed_seed = true
	sparks.seed = SEED
	sparks.process_mode = Node.PROCESS_MODE_ALWAYS
	sparks.visibility_aabb = AABB(Vector3(-14.0, -1.0, -14.0), Vector3(28.0, 14.0, 28.0))
	var motion := ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	motion.emission_ring_radius = FLOOR_RADIUS + 2.0
	motion.emission_ring_inner_radius = FLOOR_RADIUS - 1.0
	motion.emission_ring_height = 0.1
	motion.emission_ring_axis = Vector3.UP
	motion.direction = Vector3(0.0, 1.0, 0.0)
	motion.spread = 25.0
	motion.initial_velocity_min = 0.5
	motion.initial_velocity_max = 1.3
	motion.gravity = Vector3(0.0, 0.18, 0.0)
	motion.turbulence_enabled = true
	motion.turbulence_noise_strength = 0.6
	motion.turbulence_noise_scale = 2.5
	motion.turbulence_influence_min = 0.05
	motion.turbulence_influence_max = 0.2
	motion.scale_min = 0.5
	motion.scale_max = 1.3
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.8, 0.4, 0.0))
	fade.add_point(0.12, Color(1.0, 0.65, 0.25, 1.0))
	fade.set_color(2, Color(0.9, 0.2, 0.05, 0.0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	motion.color_ramp = ramp
	sparks.process_material = motion
	var dot := GradientTexture2D.new()
	var round := Gradient.new()
	round.set_color(0, Color.WHITE)
	round.set_color(1, Color(1, 1, 1, 0))
	dot.gradient = round
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	dot.width = 32
	dot.height = 32
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = dot
	material.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.5, 0.15)
	material.emission_energy_multiplier = 2.0
	material.disable_fog = true
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	quad.material = material
	sparks.draw_pass_1 = quad
	sparks.position = Vector3(0.0, 0.2, 0.0)
	add_child(sparks)
