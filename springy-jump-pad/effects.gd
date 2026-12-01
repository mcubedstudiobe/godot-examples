class_name Effects
extends RefCounted
## The finishing touches that are not the pad's own: a soft puff of sawdust and a soft round dot to draw things with. Every
## one is one shot with a fixed seed, so every launch looks the same on every run.

static var dot_texture: GradientTexture2D


## A soft round dot, white in the middle and clear at the edge.
static func soft_dot() -> GradientTexture2D:
	if dot_texture == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1, 1, 1, 1))
		gradient.set_color(1, Color(1, 1, 1, 0))
		gradient.add_point(0.45, Color(1, 1, 1, 0.55))
		dot_texture = GradientTexture2D.new()
		dot_texture.gradient = gradient
		dot_texture.fill = GradientTexture2D.FILL_RADIAL
		dot_texture.fill_from = Vector2(0.5, 0.5)
		dot_texture.fill_to = Vector2(1.0, 0.5)
		dot_texture.width = 128
		dot_texture.height = 128
	return dot_texture


## A puff of sawdust rolling out to each side of the pad as it fires, along the floor, so it never hides the spring: round puffs
## that swell and thin out, no edges. `at` is the pad's middle on the floor and `reach` how far each puff starts from it.
static func puff(parent: Node3D, at: Vector3, reach: float, power: float) -> void:
	for side in [-1.0, 1.0]:
		var particles := GPUParticles3D.new()
		particles.amount = 8
		particles.lifetime = 0.9
		particles.one_shot = true
		particles.explosiveness = 0.85
		particles.randomness = 0.35
		particles.use_fixed_seed = true
		particles.seed = 21 if side < 0.0 else 22
		particles.fixed_fps = 60
		particles.local_coords = false
		particles.visibility_aabb = AABB(Vector3(-4.0, -1.0, -4.0), Vector3(8.0, 5.0, 8.0))
		var process := ParticleProcessMaterial.new()
		process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		process.emission_sphere_radius = 0.2
		process.direction = Vector3(side, 0.18, 0.12)
		process.spread = 14.0
		process.initial_velocity_min = 1.4 + 0.8 * power
		process.initial_velocity_max = 2.2 + 1.2 * power
		process.gravity = Vector3(0.0, 0.5, 0.0)
		process.damping_min = 1.6
		process.damping_max = 2.6
		process.scale_min = 0.8
		process.scale_max = 1.3
		var grow := Curve.new()
		grow.add_point(Vector2(0.0, 0.35))
		grow.add_point(Vector2(0.4, 0.8))
		grow.add_point(Vector2(1.0, 1.1))
		var grow_texture := CurveTexture.new()
		grow_texture.curve = grow
		process.scale_curve = grow_texture
		# It is there at once, thins out and is gone: no step at either end.
		var fade := Gradient.new()
		fade.set_color(0, Color(1, 1, 1, 0.0))
		fade.set_color(1, Color(1, 1, 1, 0.0))
		fade.add_point(0.12, Color(1, 1, 1, 1.0))
		fade.add_point(0.6, Color(1, 1, 1, 0.5))
		var fade_texture := GradientTexture1D.new()
		fade_texture.gradient = fade
		process.color_ramp = fade_texture
		particles.process_material = process
		var quad := QuadMesh.new()
		quad.size = Vector2(0.5, 0.5)
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.vertex_color_use_as_albedo = true
		material.albedo_texture = soft_dot()
		material.albedo_color = Color(0.97, 0.88, 0.74, 0.5)
		quad.material = material
		particles.draw_pass_1 = quad
		parent.add_child(particles)
		particles.global_position = at + Vector3(side * reach, 0.0, 0.0)
		particles.emitting = true
		particles.finished.connect(particles.queue_free)
