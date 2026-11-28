class_name Effects
extends RefCounted
## The small effects of a landing and a second jump: little dust bunnies kicked up from the desk,
## and a ring and a few puffs of air where a plush pushes off from nothing. Everything is one shot
## with a fixed seed, so every landing looks the same on every run.

const RING := preload("res://ring.gdshader")
const BUNNY_SIZE := 160

static var bunny_texture: ImageTexture
static var puff_texture: GradientTexture2D


## A handful of dust bunnies hopping away from a landing, some each way. `power` is 0 to 1.
static func dust(parent: Node3D, at: Vector3, power: float) -> void:
	for side in [-1.0, 1.0]:
		_dust_side(parent, at, power, side)


static func _dust_side(parent: Node3D, at: Vector3, power: float, side: float) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.amount = 5
	particles.lifetime = 1.1
	particles.one_shot = true
	particles.explosiveness = 0.9
	particles.randomness = 0.4
	particles.use_fixed_seed = true
	particles.seed = 11 if side < 0.0 else 12
	particles.fixed_fps = 60
	particles.local_coords = false
	particles.visibility_aabb = AABB(Vector3(-4.0, -1.0, -4.0), Vector3(8.0, 5.0, 8.0))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.15
	process.direction = Vector3(side, 0.55, 0.0)
	process.spread = 22.0
	process.initial_velocity_min = 1.2 + 0.8 * power
	process.initial_velocity_max = 2.6 + 1.4 * power
	process.gravity = Vector3(0.0, -7.0, 0.0)
	process.damping_min = 0.8
	process.damping_max = 1.6
	process.angle_min = -25.0
	process.angle_max = 25.0
	process.scale_min = 0.8 + 0.2 * power
	process.scale_max = 1.2 + 0.3 * power
	var fade := Curve.new()
	fade.add_point(Vector2(0.0, 0.0))
	fade.add_point(Vector2(0.1, 1.0))
	fade.add_point(Vector2(0.75, 0.9))
	fade.add_point(Vector2(1.0, 0.0))
	var fade_texture := CurveTexture.new()
	fade_texture.curve = fade
	process.scale_curve = fade_texture
	particles.process_material = process
	var quad := QuadMesh.new()
	quad.size = Vector2(0.4, 0.4)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = _bunny()
	material.albedo_color = Color(1.0, 0.94, 0.84)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	quad.material = material
	particles.draw_pass_1 = quad
	parent.add_child(particles)
	particles.global_position = at
	particles.emitting = true
	particles.finished.connect(particles.queue_free)
	return particles


## The burst of air where a second jump starts: an expanding ring and a few soft puffs.
static func air_burst(parent: Node3D, at: Vector3) -> void:
	var ring := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2.2, 2.2)
	ring.mesh = quad
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = RING
	material.set_shader_parameter(&"progress", 0.0)
	ring.material_override = material
	parent.add_child(ring)
	ring.global_position = at
	var tween := ring.create_tween()
	tween.tween_property(material, "shader_parameter/progress", 1.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(ring.queue_free)
	var particles := GPUParticles3D.new()
	particles.amount = 12
	particles.lifetime = 0.5
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.use_fixed_seed = true
	particles.seed = 5
	particles.fixed_fps = 60
	particles.local_coords = false
	particles.visibility_aabb = AABB(Vector3(-3.0, -3.0, -3.0), Vector3(6.0, 6.0, 6.0))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	process.emission_ring_axis = Vector3(0.0, 0.0, 1.0)
	process.emission_ring_radius = 0.3
	process.emission_ring_inner_radius = 0.2
	process.emission_ring_height = 0.0
	process.direction = Vector3.ZERO
	process.spread = 0.0
	process.initial_velocity_min = 0.0
	process.initial_velocity_max = 0.0
	process.radial_velocity_min = 2.2
	process.radial_velocity_max = 3.0
	process.gravity = Vector3.ZERO
	process.damping_min = 2.5
	process.damping_max = 3.5
	process.scale_min = 0.45
	process.scale_max = 0.8
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.4))
	grow.add_point(Vector2(0.35, 1.0))
	grow.add_point(Vector2(1.0, 0.0))
	var grow_texture := CurveTexture.new()
	grow_texture.curve = grow
	process.scale_curve = grow_texture
	particles.process_material = process
	var puff := QuadMesh.new()
	puff.size = Vector2(0.4, 0.4)
	var puff_material := StandardMaterial3D.new()
	puff_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	puff_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff_material.albedo_texture = _puff()
	puff_material.albedo_color = Color(0.9, 0.96, 1.0, 0.3)
	puff.material = puff_material
	particles.draw_pass_1 = puff
	parent.add_child(particles)
	particles.global_position = at
	particles.emitting = true
	particles.finished.connect(particles.queue_free)


## A soft round dot, white in the middle and clear at the edge.
static func soft_dot() -> GradientTexture2D:
	return _puff()


static func _puff() -> GradientTexture2D:
	if puff_texture == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1, 1, 1, 1))
		gradient.set_color(1, Color(1, 1, 1, 0))
		gradient.add_point(0.45, Color(1, 1, 1, 0.55))
		puff_texture = GradientTexture2D.new()
		puff_texture.gradient = gradient
		puff_texture.fill = GradientTexture2D.FILL_RADIAL
		puff_texture.fill_from = Vector2(0.5, 0.5)
		puff_texture.fill_to = Vector2(1.0, 0.5)
		puff_texture.width = 128
		puff_texture.height = 128
	return puff_texture


## A dust bunny, drawn once: a fuzzy body of fine hairs, two ears, a pair of eyes and a tail tuft.
static func _bunny() -> ImageTexture:
	if bunny_texture != null:
		return bunny_texture
	var n := BUNNY_SIZE
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var alpha := PackedFloat32Array()
	alpha.resize(n * n)
	var shade := PackedFloat32Array()
	shade.resize(n * n)
	var centre := Vector2(n * 0.5, n * 0.58)
	# The body: a soft, fuzzy blob.
	_blob(alpha, shade, n, centre, Vector2(0.27, 0.23) * n, 0.0, 0.85, 1.0)
	# Two long ears, tilted a little apart.
	_blob(alpha, shade, n, centre + Vector2(-0.12, -0.27) * n, Vector2(0.05, 0.15) * n, -0.2, 0.8, 0.9)
	_blob(alpha, shade, n, centre + Vector2(0.12, -0.27) * n, Vector2(0.05, 0.15) * n, 0.2, 0.8, 0.9)
	# A tail tuft.
	_blob(alpha, shade, n, centre + Vector2(0.25, 0.1) * n, Vector2(0.08, 0.08) * n, 0.0, 0.8, 1.15)
	# Hundreds of hairs reaching out of the body, long wisps at the edge.
	for i in 220:
		var a := rng.randf() * TAU
		var from := centre + Vector2(cos(a), sin(a) * 0.85) * rng.randf_range(0.05, 0.22) * n
		var length := rng.randf_range(0.06, 0.2) * n
		var bend := rng.randf_range(-0.6, 0.6)
		var tone := rng.randf_range(0.7, 1.15)
		for s in 24:
			var t := float(s) / 23.0
			var p := from + Vector2(cos(a + bend * t), sin(a + bend * t)) * length * t
			_dab(alpha, shade, n, p, 0.9 * (1.0 - t * 0.7), tone)
	var image := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var eye := Color(0.1, 0.07, 0.07)
	for y in n:
		for x in n:
			var i := y * n + x
			var a := clampf(alpha[i], 0.0, 1.0)
			var tone := clampf(shade[i], 0.55, 1.15)
			var c := Color(0.78, 0.74, 0.72) * tone
			c.a = a
			image.set_pixel(x, y, c)
	# Eyes on top of the fuzz, with a tiny highlight each.
	for side in [-1.0, 1.0]:
		var e := centre + Vector2(side * 0.115, -0.02) * n
		_disc(image, e, 0.042 * n, eye)
		_disc(image, e + Vector2(-0.012, -0.014) * n, 0.014 * n, Color(1, 1, 1))
	image.generate_mipmaps()
	bunny_texture = ImageTexture.create_from_image(image)
	return bunny_texture


static func _dab(alpha: PackedFloat32Array, shade: PackedFloat32Array, n: int, p: Vector2, strength: float, tone: float) -> void:
	var x := int(p.x)
	var y := int(p.y)
	for dy in 2:
		for dx in 2:
			var px := x + dx
			var py := y + dy
			if px < 0 or py < 0 or px >= n or py >= n:
				continue
			var i := py * n + px
			alpha[i] = maxf(alpha[i], strength * 0.8)
			shade[i] = maxf(shade[i], tone)


static func _blob(alpha: PackedFloat32Array, shade: PackedFloat32Array, n: int, centre: Vector2, radii: Vector2, tilt: float, strength: float, tone: float) -> void:
	var cs := cos(tilt)
	var sn := sin(tilt)
	for y in n:
		for x in n:
			var d := Vector2(x, y) - centre
			var local := Vector2(d.x * cs + d.y * sn, -d.x * sn + d.y * cs)
			var r := (local / radii).length()
			var a := clampf((1.0 - r) * 3.0 + 0.2, 0.0, 1.0) * strength
			if a > 0.0:
				var i := y * n + x
				alpha[i] = maxf(alpha[i], a)
				shade[i] = maxf(shade[i], tone * (0.9 + 0.1 * (1.0 - r)))


static func _disc(image: Image, centre: Vector2, radius: float, colour: Color) -> void:
	for y in range(int(centre.y - radius - 1.0), int(centre.y + radius + 2.0)):
		for x in range(int(centre.x - radius - 1.0), int(centre.x + radius + 2.0)):
			var d := Vector2(x, y).distance_to(centre)
			if d < radius + 1.0 and x >= 0 and y >= 0 and x < image.get_width() and y < image.get_height():
				var k := clampf(radius + 0.5 - d, 0.0, 1.0)
				var base := image.get_pixel(x, y)
				var out := base.lerp(colour, k)
				out.a = maxf(base.a, k)
				image.set_pixel(x, y, out)
