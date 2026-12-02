class_name Effects
extends RefCounted
## Builds the three effects a rocket carries (the spark trail, the burst and the bang) and its cardboard body. None of this is the
## lesson: rocket.gd is. These are only the looks and the sound, kept apart so the lesson reads on its own.

const BANG_STREAM := preload("res://sounds/bang.wav")
## How loud the bang is, in decibels (the video's mix sets the final level).
const BANG_DB := 0.0
## How many stars a burst throws, how fast they leave, and how hard the air slows them (metres per second, and per second squared). A star stops
## after speed / drag seconds, about 0.8 s, some 3 m from where it started.
const BURST_AMOUNT := 650
const BURST_SPEED := 7.5
const BURST_SPEED_SPREAD := 0.5
const BURST_DRAG := 9.4
## 0 lets every star leave together, 1 spreads them over the whole lifetime. A one-shot burst finishes `lifetime * (2 - explosiveness)`
## seconds after it starts.
const BURST_EXPLOSIVENESS := 0.85
const TRAIL_AMOUNT := 140
## Each palette is a star's colour at three moments of its life: white-hot, its own colour, and a dim ember. The values are above 1 so they glow.
const PALETTES := [
	[Color(2.0, 1.6, 0.8), Color(1.5, 0.85, 0.16), Color(0.6, 0.22, 0.03)],
	[Color(2.0, 1.2, 1.1), Color(1.7, 0.18, 0.2), Color(0.5, 0.05, 0.1)],
	[Color(1.2, 1.8, 2.2), Color(0.3, 1.3, 2.0), Color(0.2, 0.15, 0.9)],
]
const PAPER := [Color("#e6492d"), Color("#2c9a52"), Color("#2b6fd8")]

static var _spark: GradientTexture2D


## A soft round dot that fades to nothing at its edge, so a spark is never a visible square.
static func spark_texture() -> GradientTexture2D:
	if _spark == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.18, 0.5, 1.0])
		gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0)])
		_spark = GradientTexture2D.new()
		_spark.gradient = gradient
		_spark.fill = GradientTexture2D.FILL_RADIAL
		_spark.fill_from = Vector2(0.5, 0.5)
		_spark.fill_to = Vector2(0.5, 0.0)
		_spark.width = 64
		_spark.height = 64
	return _spark


## `in_sky` sprites ignore depth, so a building in the skyline never hides a shell that is, to the eye, above the city.
static func spark_material(in_sky := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.no_depth_test = in_sky
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = spark_texture()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	return m


static func _ramp(colours: Array, offsets: Array) -> GradientTexture1D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array(offsets)
	gradient.colors = PackedColorArray(colours)
	var texture := GradientTexture1D.new()
	texture.gradient = gradient
	texture.use_hdr = true
	return texture


static func _curve(points: Array) -> CurveTexture:
	var curve := Curve.new()
	for p: Vector2 in points:
		curve.add_point(p)
	var texture := CurveTexture.new()
	texture.curve = curve
	return texture


## The spark trail: a looping emitter whose sparks fall behind the rocket and fade. It stays off until the rocket is lit.
static func make_trail(lifetime: float, seed: int) -> GPUParticles3D:
	var material := ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	material.emission_sphere_radius = 0.03
	material.direction = Vector3.DOWN
	material.spread = 45.0
	material.initial_velocity_min = 1.0
	material.initial_velocity_max = 2.8
	material.gravity = Vector3(0.0, -3.2, 0.0)
	material.damping_min = 0.4
	material.damping_max = 0.9
	material.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	material.scale_min = 0.7
	material.scale_max = 1.2
	material.scale_curve = _curve([Vector2(0.0, 1.0), Vector2(0.45, 0.6), Vector2(1.0, 0.0)])
	material.color_ramp = _ramp([Color(3.4, 2.7, 1.5), Color(2.2, 1.1, 0.28), Color(0.8, 0.22, 0.04)], [0.0, 0.4, 1.0])
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.45, 0.45)
	mesh.material = spark_material()
	var trail := GPUParticles3D.new()
	trail.name = "Trail"
	trail.amount = TRAIL_AMOUNT
	trail.lifetime = lifetime
	trail.one_shot = false
	trail.emitting = false
	trail.explosiveness = 0.0
	trail.local_coords = false
	trail.fixed_fps = 60
	trail.use_fixed_seed = true
	trail.seed = seed
	trail.visibility_aabb = AABB(Vector3(-9, -9, -9), Vector3(18, 18, 18))
	trail.process_material = material
	trail.draw_pass_1 = mesh
	return trail


## The burst: one shot of stars that fly out in every direction, slow down, sag and go out. Started later by `restart()`.
static func make_burst(lifetime: float, palette: int, seed: int) -> GPUParticles3D:
	var colours: Array = PALETTES[palette % PALETTES.size()]
	var material := ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE_SURFACE
	material.emission_sphere_radius = 0.1
	material.direction = Vector3.UP
	material.spread = 180.0
	material.initial_velocity_min = BURST_SPEED - BURST_SPEED_SPREAD
	material.initial_velocity_max = BURST_SPEED + BURST_SPEED_SPREAD
	material.damping_min = BURST_DRAG * 0.9
	material.damping_max = BURST_DRAG * 1.1
	material.gravity = Vector3(0.0, -1.5, 0.0)
	material.lifetime_randomness = 0.25
	material.scale_min = 0.8
	material.scale_max = 1.25
	material.scale_curve = _curve([Vector2(0.0, 0.55), Vector2(0.12, 1.0), Vector2(0.7, 0.8), Vector2(1.0, 0.0)])
	material.color_ramp = _ramp([colours[0], colours[1], colours[1], colours[2]], [0.0, 0.18, 0.62, 1.0])
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.34, 0.34)
	mesh.material = spark_material(true)
	var burst := GPUParticles3D.new()
	burst.name = "Burst"
	burst.amount = BURST_AMOUNT
	burst.lifetime = lifetime
	burst.one_shot = true
	burst.emitting = false
	burst.explosiveness = BURST_EXPLOSIVENESS
	burst.local_coords = false
	burst.fixed_fps = 60
	burst.use_fixed_seed = true
	burst.seed = seed
	burst.visibility_aabb = AABB(Vector3(-9, -9, -9), Vector3(18, 18, 18))
	burst.process_material = material
	burst.draw_pass_1 = mesh
	return burst


## A hiss of fine sparks where a lit fuse spits, once, as the sparkler touches the rocket's tail.
static func make_fuse_fizz(seed: int) -> GPUParticles3D:
	var material := ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	material.emission_sphere_radius = 0.01
	material.direction = Vector3(0.2, 1.0, 0.3)
	material.spread = 55.0
	material.initial_velocity_min = 0.6
	material.initial_velocity_max = 2.0
	material.gravity = Vector3(0.0, -4.0, 0.0)
	material.damping_min = 0.8
	material.damping_max = 1.6
	material.scale_min = 0.5
	material.scale_max = 1.0
	material.scale_curve = _curve([Vector2(0.0, 1.0), Vector2(1.0, 0.0)])
	material.color_ramp = _ramp([Color(3.0, 2.5, 1.4), Color(1.7, 0.8, 0.2), Color(0.4, 0.1, 0.02)], [0.0, 0.45, 1.0])
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.07, 0.07)
	mesh.material = spark_material()
	var fizz := GPUParticles3D.new()
	fizz.name = "FuseFizz"
	fizz.amount = 36
	fizz.lifetime = 0.5
	fizz.one_shot = true
	fizz.emitting = false
	fizz.explosiveness = 0.0
	fizz.local_coords = false
	fizz.fixed_fps = 60
	fizz.use_fixed_seed = true
	fizz.seed = 900 + seed
	fizz.visibility_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
	fizz.process_material = material
	fizz.draw_pass_1 = mesh
	return fizz


## The bang. Heard from where it goes off, so it pans toward the side of the sky the burst is in.
static func make_bang() -> AudioStreamPlayer3D:
	var bang := AudioStreamPlayer3D.new()
	bang.name = "Bang"
	bang.stream = BANG_STREAM
	bang.volume_db = BANG_DB
	bang.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	bang.max_distance = 0.0
	return bang


## The rocket's cardboard body, built along +Y from the tail: a paper tube with a painted band and a cone nose, three fins and a
## thin stick that runs down into the bottle.
static func make_body(palette: int) -> Node3D:
	var root := Node3D.new()
	var paper := StandardMaterial3D.new()
	paper.albedo_color = PAPER[palette % PAPER.size()]
	paper.roughness = 0.55
	var band := StandardMaterial3D.new()
	band.albedo_color = Color("#f6e7b6")
	band.roughness = 0.6
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("#e9b23a")
	gold.metallic = 0.5
	gold.roughness = 0.35
	var bamboo := StandardMaterial3D.new()
	bamboo.albedo_color = Color("#c79a52")
	bamboo.roughness = 0.6
	var tube := CylinderMesh.new()
	tube.top_radius = 0.05
	tube.bottom_radius = 0.05
	tube.height = 0.34
	tube.radial_segments = 20
	tube.rings = 1
	_part(root, tube, paper, Vector3(0.0, 0.17, 0.0))
	var ring := CylinderMesh.new()
	ring.top_radius = 0.053
	ring.bottom_radius = 0.053
	ring.height = 0.045
	ring.radial_segments = 20
	ring.rings = 1
	_part(root, ring, band, Vector3(0.0, 0.1, 0.0))
	_part(root, ring, band, Vector3(0.0, 0.26, 0.0))
	var base := CylinderMesh.new()
	base.top_radius = 0.052
	base.bottom_radius = 0.052
	base.height = 0.03
	base.radial_segments = 20
	base.rings = 1
	_part(root, base, gold, Vector3(0.0, 0.015, 0.0))
	var nose := CylinderMesh.new()
	nose.top_radius = 0.002
	nose.bottom_radius = 0.05
	nose.height = 0.17
	nose.radial_segments = 20
	nose.rings = 1
	_part(root, nose, band, Vector3(0.0, 0.425, 0.0))
	var cap := SphereMesh.new()
	cap.radius = 0.012
	cap.height = 0.024
	cap.radial_segments = 10
	cap.rings = 5
	_part(root, cap, gold, Vector3(0.0, 0.512, 0.0))
	for k in 3:
		var fin := BoxMesh.new()
		fin.size = Vector3(0.1, 0.12, 0.01)
		var holder := Node3D.new()
		holder.rotation = Vector3(0.0, TAU * k / 3.0, 0.0)
		root.add_child(holder)
		_part(holder, fin, paper, Vector3(0.07, 0.07, 0.0))
	var stick := CylinderMesh.new()
	stick.top_radius = 0.009
	stick.bottom_radius = 0.009
	stick.height = 0.62
	stick.radial_segments = 8
	stick.rings = 1
	_part(root, stick, bamboo, Vector3(0.0, -0.31, 0.0))
	return root


static func _part(parent: Node3D, mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance
