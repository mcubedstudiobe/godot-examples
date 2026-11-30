extends RefCounted
## What makes a factory reject a reject, and the pieces it breaks into: each enemy's colour and its
## stitched patch or odd button, the pieces of the plush that fly apart (cut from its own mesh, so
## they look like it), tufts of stuffing, and the little puff when it pops.

const Props := preload("res://props.gd")
## The plush file's mesh is cut at its own seams into pieces (plush/plush_pieces.glb). Each piece
## follows the bone that carried that part of the plush until the moment it breaks away.
const BONES := {
	&"ball": &"DEF-hips", &"plate": &"DEF-head", &"ears": &"DEF-head",
	&"arm_l": &"DEF-hand.L", &"arm_r": &"DEF-hand.R", &"leg_l": &"DEF-shin.L", &"leg_r": &"DEF-shin.R",
}
const FADE_SHADER := preload("res://plush_fade.gdshader")
const STUFFING := Color("#a89c80")
const PIECE_MASS := {&"ball": 1.6, &"plate": 0.8, &"ears": 0.5, &"arm_l": 0.25, &"arm_r": 0.25, &"leg_l": 0.3, &"leg_r": 0.3}
const DEFLATE_SECONDS := 0.25

## Where the accessories sit, in the head bone's own frame (its Y runs up, its Z to the front).
const BELLY := Vector3(0.0, -0.1, 0.36)

## The four rejects, in the order the mallet takes them down.
const ENEMIES := [
	{"hue": 0.33, "saturation": 0.95, "accessories": [
		{"kind": "patch", "color": Color("#f08a24"), "thread": Color("#fff2c9"), "at": Vector3(0.12, -0.08, 0.35), "size": 0.2, "tilt": 8.0},
		{"kind": "button", "color": Color("#2b2b2b"), "at": Vector3(-0.14, 0.0, 0.37), "radius": 0.06}]},
	{"hue": 0.84, "saturation": 1.05, "accessories": [
		{"kind": "button", "color": Color("#ffd23f"), "at": Vector3(0.0, -0.06, 0.37), "radius": 0.12}]},
	{"hue": 0.11, "saturation": 1.1, "accessories": [
		{"kind": "button", "color": Color("#2f6fe0"), "at": Vector3(-0.15, 0.0, 0.36), "radius": 0.075},
		{"kind": "button", "color": Color("#f4f1ea"), "at": Vector3(0.12, -0.1, 0.36), "radius": 0.095}]},
	{"hue": 0.64, "saturation": 1.0, "accessories": [
		{"kind": "patch", "color": Color("#1fb5a3"), "thread": Color("#ffffff"), "at": Vector3(-0.1, -0.08, 0.35), "size": 0.24, "tilt": -12.0},
		{"kind": "button", "color": Color("#e8483a"), "at": Vector3(0.16, 0.02, 0.36), "radius": 0.06}]},
	{"hue": 0.52, "saturation": 1.0, "accessories": [
		{"kind": "patch", "color": Color("#ffd23f"), "thread": Color("#3a2a52"), "at": Vector3(0.1, -0.1, 0.35), "size": 0.22, "tilt": 10.0},
		{"kind": "button", "color": Color("#f08a24"), "at": Vector3(-0.16, 0.02, 0.37), "radius": 0.07}]},
]
const BOSS := {"hue": 0.46, "saturation": 1.15, "accessories": [
	{"kind": "patch", "color": Color("#3a2a52"), "thread": Color("#ffd23f"), "at": Vector3(0.0, -0.1, 0.35), "size": 0.3, "tilt": 4.0},
	{"kind": "button", "color": Color("#ffd23f"), "at": Vector3(-0.2, 0.04, 0.37), "radius": 0.07},
	{"kind": "button", "color": Color("#25c2a0"), "at": Vector3(0.2, 0.02, 0.37), "radius": 0.09}]}


## Sew a reject's patch and buttons onto its belly, replacing whatever it wore before.
static func dress_enemy(enemy: Plush, look: Dictionary) -> void:
	for old in enemy.get_meta(&"dress", []):
		if is_instance_valid(old):
			old.queue_free()
	var worn: Array[Node] = []
	var head := BoneAttachment3D.new()
	head.bone_name = &"DEF-head"
	enemy.skeleton.add_child(head)
	worn.append(head)
	var accessories: Array[Node3D] = []
	for item: Dictionary in look.accessories:
		var thing: Node3D
		if item.kind == "patch":
			thing = Props.make_patch(item.color, item.thread, item.size, item.tilt)
			thing.set_meta(&"extent", Vector3(item.size, item.size, 0.03))
		else:
			thing = Props.make_button(item.color, item.radius)
			thing.set_meta(&"extent", Vector3(item.radius * 2.0, item.radius * 2.0, item.radius * 0.5))
		thing.position = item.at
		head.add_child(thing)
		accessories.append(thing)
	enemy.set_meta(&"dress", worn)
	enemy.set_meta(&"accessories", accessories)


## The pieces of a plush at the moment it pops: one RigidBody3D per piece, put where its bone
## has it and as swollen as the plush is, deflating to its true size as it goes.
static func make_pieces(scene: PackedScene, enemy: Plush, size: float, swollen: Vector3) -> Array[RigidBody3D]:
	var root := scene.instantiate()
	var skeleton := enemy.skeleton
	var out: Array[RigidBody3D] = []
	var bouncy := PhysicsMaterial.new()
	bouncy.friction = 0.8
	bouncy.bounce = 0.3
	for node in root.get_children():
		var source := node as MeshInstance3D
		var key := StringName(String(source.name).trim_prefix("Piece_"))
		var bone := skeleton.find_bone(BONES[key])
		var move := skeleton.get_bone_global_pose(bone) * skeleton.get_bone_global_rest(bone).affine_inverse()
		var world := skeleton.global_transform * move * Transform3D(Basis.IDENTITY, source.position)
		var body := RigidBody3D.new()
		body.mass = PIECE_MASS[key] * size
		body.physics_material_override = bouncy
		body.linear_damp = 0.25
		body.angular_damp = 1.2
		# Pieces land on the floor and on nothing else, so the ones that start inside each other
		# cannot shove each other apart.
		body.collision_layer = 2
		body.collision_mask = 1
		body.contact_monitor = true
		body.max_contacts_reported = 2
		var visual := Node3D.new()
		visual.name = "Visual"
		visual.scale = swollen
		var shown := MeshInstance3D.new()
		shown.mesh = source.mesh
		visual.add_child(shown)
		body.add_child(visual)
		var fades: Array = []
		_skin(shown, enemy.tint, fades)
		body.set_meta(&"fades", fades)
		var shape := CollisionShape3D.new()
		var hull := source.mesh.create_convex_shape(true, false) as ConvexPolygonShape3D
		var points := hull.points
		for i in points.size():
			points[i] *= size
		hull.points = points
		shape.shape = hull
		body.add_child(shape)
		body.set_meta(&"thump", true)
		body.set_meta(&"size", size)
		if key == &"plate":
			body.set_meta(&"face", true)
		body.transform = Transform3D(world.basis.orthonormalized(), world.origin)
		out.append(body)
		var deflate := body.create_tween()
		deflate.tween_property(visual, "scale", Vector3.ONE * size, DEFLATE_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	root.free()
	return out


## The plush material on the cloth of a piece, and cream, fluffy stuffing on every tear.
static func _skin(shown: MeshInstance3D, plush_material: ShaderMaterial, fades: Array) -> void:
	var mesh := shown.mesh
	for i in mesh.get_surface_count():
		var material := mesh.surface_get_material(i)
		var named := material.resource_name if material != null else ""
		var mine: Material = stuffing() if named == "Stuffing" else _fading_copy(plush_material)
		fades.append(mine)
		shown.set_surface_override_material(i, mine)


## The plush's look on the blended shader, with a material of its own so one piece can fade alone.
static func _fading_copy(plush_material: ShaderMaterial) -> ShaderMaterial:
	var copy := ShaderMaterial.new()
	copy.shader = FADE_SHADER
	for uniform: Dictionary in plush_material.shader.get_shader_uniform_list():
		var key: StringName = uniform.name
		copy.set_shader_parameter(key, plush_material.get_shader_parameter(key))
	return copy


## Set how solid a piece is, through each of its own materials.
static func set_solid(materials: Array, amount: float) -> void:
	for material in materials:
		if material is ShaderMaterial:
			material.set_shader_parameter(&"fade", amount)
		elif material is StandardMaterial3D:
			material.albedo_color.a = amount


## Fluff for the stuffing: a seeded noise bump, mapped in object space so a tear needs no UVs.
static var _fluff: NoiseTexture2D

static func fluff() -> NoiseTexture2D:
	if _fluff == null:
		var noise := FastNoiseLite.new()
		noise.seed = 11
		noise.frequency = 0.045
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.fractal_octaves = 3
		_fluff = NoiseTexture2D.new()
		_fluff.noise = noise
		_fluff.width = 256
		_fluff.height = 256
		_fluff.seamless = true
		_fluff.as_normal_map = true
		_fluff.bump_strength = 14.0
	return _fluff


static func stuffing() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = STUFFING
	material.roughness = 1.0
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	material.normal_enabled = true
	material.normal_texture = fluff()
	material.normal_scale = 1.4
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * 2.2
	material.rim_enabled = true
	material.rim = 0.3
	material.rim_tint = 0.5
	return material


## The patch and the buttons come away as small pieces of their own.
static func detach_accessories(enemy: Plush) -> Array[RigidBody3D]:
	var out: Array[RigidBody3D] = []
	for thing: Node3D in enemy.get_meta(&"accessories", []):
		if not is_instance_valid(thing):
			continue
		var world := thing.global_transform
		var extent: Vector3 = thing.get_meta(&"extent")
		var body := RigidBody3D.new()
		body.mass = 0.08
		body.collision_layer = 2
		body.collision_mask = 1
		body.linear_damp = 0.2
		var visual := Node3D.new()
		visual.name = "Visual"
		body.add_child(visual)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = extent * world.basis.get_scale()
		shape.shape = box
		body.add_child(shape)
		body.transform = Transform3D(world.basis.orthonormalized(), world.origin)
		thing.get_parent().remove_child(thing)
		thing.transform = Transform3D(Basis.from_scale(world.basis.get_scale()), Vector3.ZERO)
		visual.add_child(thing)
		out.append(body)
	return out


## Tufts of stuffing: little cream balls that fall slowly and bounce softly.
static func make_tufts(count: int, point: Vector3, size: float, rng: RandomNumberGenerator) -> Array[RigidBody3D]:
	var out: Array[RigidBody3D] = []
	var soft := PhysicsMaterial.new()
	soft.bounce = 0.35
	soft.friction = 1.0
	var material := stuffing()
	for i in count:
		var radius := rng.randf_range(0.05, 0.11) * size
		var body := RigidBody3D.new()
		body.mass = 0.05
		body.gravity_scale = 0.45
		body.linear_damp = 1.4
		body.angular_damp = 2.0
		body.physics_material_override = soft
		body.collision_layer = 2
		body.collision_mask = 1
		var visual := Node3D.new()
		visual.name = "Visual"
		var mesh := SphereMesh.new()
		mesh.radius = radius
		mesh.height = radius * 1.7
		mesh.radial_segments = 16
		mesh.rings = 8
		mesh.material = material
		body.set_meta(&"fades", [material])
		var shown := MeshInstance3D.new()
		shown.mesh = mesh
		visual.add_child(shown)
		body.add_child(visual)
		var shape := CollisionShape3D.new()
		var ball := SphereShape3D.new()
		ball.radius = radius
		shape.shape = ball
		body.add_child(shape)
		body.position = point + Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.1, 0.25), rng.randf_range(-0.2, 0.2)) * size
		out.append(body)
	return out


## A puff of stuffing where the plush popped.
static func puff(parent: Node3D, point: Vector3, size: float) -> void:
	var particles := GPUParticles3D.new()
	particles.emitting = false
	particles.one_shot = true
	particles.amount = 18
	particles.lifetime = 1.1
	particles.explosiveness = 1.0
	particles.use_fixed_seed = true
	particles.seed = 7
	var motion := ParticleProcessMaterial.new()
	motion.direction = Vector3.UP
	motion.spread = 180.0
	motion.initial_velocity_min = 1.0 * size
	motion.initial_velocity_max = 3.2 * size
	motion.gravity = Vector3(0.0, -1.2, 0.0)
	motion.damping_min = 1.5
	motion.damping_max = 2.5
	motion.angle_min = -180.0
	motion.angle_max = 180.0
	motion.scale_min = 0.6
	motion.scale_max = 1.4
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	motion.color_ramp = ramp
	particles.process_material = motion
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color(0.82, 0.78, 0.7, 0.55)
	var falloff := Gradient.new()
	falloff.set_color(0, Color(1, 1, 1, 1))
	falloff.set_color(1, Color(1, 1, 1, 0))
	var dot := GradientTexture2D.new()
	dot.gradient = falloff
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	material.albedo_texture = dot
	var quad := QuadMesh.new()
	quad.size = Vector2(0.3, 0.3) * size
	quad.material = material
	particles.draw_pass_1 = quad
	parent.add_child(particles)
	particles.global_position = point
	particles.restart()


## Rock a piece up onto its rim, its face (the +Z of the plush) turned to the camera and tilted up,
## so its X eyes can be read. It is frozen where it ends, resting on the floor.
static func rock_up(owner: Node, piece: RigidBody3D, camera_at: Vector3, tilt_degrees: float, seconds: float) -> void:
	piece.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	piece.freeze = true
	var toward := (camera_at - piece.global_position) * Vector3(1.0, 0.0, 1.0)
	toward = toward.normalized()
	var t := deg_to_rad(tilt_degrees)
	var dir := toward * cos(t) + Vector3.UP * sin(t)
	var basis := Basis.looking_at(-dir, Vector3.UP)
	var shown := piece.get_node("Visual").get_child(0) as MeshInstance3D
	var scale_of: Vector3 = piece.get_node("Visual").scale
	var lowest := INF
	var box := shown.mesh.get_aabb()
	for corner in 8:
		var p: Vector3 = box.get_endpoint(corner) * scale_of
		lowest = minf(lowest, (basis * p).y)
	var end := Transform3D(basis, Vector3(piece.global_position.x, -lowest + 0.02, piece.global_position.z))
	var start := piece.global_transform
	var tween := owner.create_tween()
	tween.tween_method(func(k: float) -> void:
		if is_instance_valid(piece):
			piece.global_transform = start.interpolate_with(end, k), 0.0, 1.0, seconds) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
