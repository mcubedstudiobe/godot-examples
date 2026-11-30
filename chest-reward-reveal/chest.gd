class_name Chest
extends Node3D
## The treasure chest: an iron-bound wooden body, a rounded lid on a hinge at the back, a heap of
## gold inside, a light inside that can spill out through the gap, and a burst of gold sparks.
## It knows what each move looks like (a bump, a crack of the lid, a flip open), and cave.gd
## decides when each one happens. Its tweens are bound to this node, so while the tree is paused
## they keep running only because cave.gd sets this node to always process.

const Props := preload("res://props.gd")
const RAYS := preload("res://rays.gdshader")

const BODY := Vector3(1.45, 0.46, 0.72)
const WALL := 0.05
const LID_RADIUS := 0.36
## The sword lies on the gold inside, this high above the floor of the chest, its pommel at the left.
const SWORD_REST := Vector3(-0.58, 0.55, 0.1)
const COINS_IN_CHEST := 380
## The light inside, a thin blade of it through the crack in the lid, and the gold light that falls
## out of the gap onto the floor and the plush. Once the lid is wide open the blade and most of the
## falling light fade, and what is left is the glow on the coin bed.
const LIGHT_COLOUR := Color("#ffc24a")
const LIGHT_ENERGY := 6.0
const LIGHT_RANGE := 2.8
const BLADE_SIZE := Vector2(1.25, 0.42)
const BLADE_STRENGTH := 0.55
const BED_GLOW_SIZE := 1.0
const BED_GLOW_ALPHA := 0.38
const FALL_ENERGY := 9.0
const FALL_RANGE := 4.2
const FALL_ANGLE := 52.0
## Where the falling light goes, in the chest's frame: out to the front and the plush's side.
const FALL_TARGET := Vector3(-1.1, 0.2, 1.6)
## The blade and the falling light fade out between these two lid angles.
const BLADE_FADE_FROM := 12.0
const BLADE_FADE_TO := 40.0
## The light flickers a little all the time, so the chest is visibly alive while the rest of the cave waits.
const FLICKER := 0.07
const FLICKER_RATE := 5.0
## The lid bump: it jumps up, then drops back with a bounce.
const BUMP_UP_SECONDS := 0.07
const BUMP_DOWN_SECONDS := 0.3
## The lid flips open this far, this fast.
const FLIP_DEGREES := 108.0
const FLIP_SECONDS := 0.32
const SPARKS := 90
const SEED := 20261130

var lid: Node3D
var light: OmniLight3D
var rays: MeshInstance3D
var rays_material := ShaderMaterial.new()
var glare: MeshInstance3D
var bed_glow: MeshInstance3D
var fall: SpotLight3D
var sparks: GPUParticles3D
var tween: Tween
var flicker_time := 0.0
var rest_position := Vector3.ZERO

## The lid's opening in degrees, and how much light is spilling (0 to 1). Everything that
## depends on them follows from the setters.
var lid_degrees := 0.0:
	set(value):
		lid_degrees = value
		if lid != null:
			lid.rotation_degrees.x = -value
		_apply_spill()
var spill := 0.0:
	set(value):
		spill = value
		_apply_spill()


func _ready() -> void:
	rest_position = position
	_build_body()
	_build_lid()
	_build_gold()
	_build_light()
	_build_sparks()


func _build_body() -> void:
	var planks := Props.wood(Color("#7a4519"), Color("#3f2009"), 4.0)
	var dark := Props.wood(Color("#3a1d0c"), Color("#1d0d05"), 4.0)
	var iron := Props.metal(Color("#4b5058"), 0.38)
	var brass := Props.gold(0.28)
	# Four walls and a floor, so the inside is hollow and the lid can open on it.
	Props.part(self, Props.box(Vector3(BODY.x, WALL, BODY.z)), dark, Vector3(0.0, WALL * 0.5, 0.0))
	Props.part(self, Props.box(Vector3(BODY.x, BODY.y, WALL)), planks, Vector3(0.0, BODY.y * 0.5, BODY.z * 0.5 - WALL * 0.5))
	Props.part(self, Props.box(Vector3(BODY.x, BODY.y, WALL)), planks, Vector3(0.0, BODY.y * 0.5, -BODY.z * 0.5 + WALL * 0.5))
	for side in [-1.0, 1.0]:
		Props.part(self, Props.box(Vector3(WALL, BODY.y, BODY.z - WALL * 2.0)), planks, Vector3(side * (BODY.x * 0.5 - WALL * 0.5), BODY.y * 0.5, 0.0))
	# Iron straps round the body at both ends and the corners, with a row of rivets on each.
	for side in [-1.0, 1.0]:
		var x: float = side * (BODY.x * 0.5 - 0.17)
		Props.part(self, Props.box(Vector3(0.085, BODY.y + 0.012, BODY.z + 0.014)), iron, Vector3(x, BODY.y * 0.5, 0.0))
		for z in [-1.0, 1.0]:
			for y in [0.07, 0.22, 0.37]:
				Props.part(self, Props.sphere(0.014, 16), brass, Vector3(x, y, z * (BODY.z * 0.5 + 0.007)))
		Props.part(self, Props.box(Vector3(0.1, BODY.y + 0.02, 0.1)), iron, Vector3(side * (BODY.x * 0.5 - 0.0), BODY.y * 0.5, BODY.z * 0.5 - 0.0))
		Props.part(self, Props.box(Vector3(0.1, BODY.y + 0.02, 0.1)), iron, Vector3(side * (BODY.x * 0.5 - 0.0), BODY.y * 0.5, -BODY.z * 0.5 + 0.0))
	# A brass lock plate on the front, with a keyhole.
	Props.part(self, Props.box(Vector3(0.16, 0.2, 0.02)), brass, Vector3(0.0, 0.34, BODY.z * 0.5 + 0.01))
	Props.part(self, Props.cylinder(0.018, 0.024, -1.0, 24), Props.material(Color("#150a05"), 0.8), Vector3(0.0, 0.35, BODY.z * 0.5 + 0.022), Vector3(90.0, 0.0, 0.0))
	Props.part(self, Props.box(Vector3(0.012, 0.045, 0.024)), Props.material(Color("#150a05"), 0.8), Vector3(0.0, 0.318, BODY.z * 0.5 + 0.022))
	# Little feet.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Props.part(self, Props.sphere(0.045, 24), iron, Vector3(sx * (BODY.x * 0.5 - 0.06), 0.0, sz * (BODY.z * 0.5 - 0.06)))


func _build_lid() -> void:
	lid = Node3D.new()
	lid.name = "Lid"
	lid.position = Vector3(0.0, BODY.y, -BODY.z * 0.5)
	add_child(lid)
	var planks := Props.wood(Color("#80491b"), Color("#40210a"), 3.0)
	planks.set_shader_parameter(&"mode", 1)
	planks.set_shader_parameter(&"length_scale", 2.0)
	Props.part(lid, Props.half_barrel(LID_RADIUS, BODY.x, 48, 8), planks)
	var iron := Props.metal(Color("#4b5058"), 0.38)
	var brass := Props.gold(0.28)
	for x in [-0.42, 0.42]:
		Props.part(lid, Props.half_barrel(LID_RADIUS, 0.085, 48, 1, 0.012), iron, Vector3(x, 0.0, 0.0))
	# A brass lip along the front edge and a hasp that falls over the lock.
	Props.part(lid, Props.cylinder(0.018, BODY.x + 0.01, -1.0, 24), brass, Vector3(0.0, 0.0, LID_RADIUS * 2.0), Vector3(0.0, 0.0, 90.0))
	Props.part(lid, Props.box(Vector3(0.1, 0.12, 0.016)), brass, Vector3(0.0, -0.03, LID_RADIUS * 2.0 + 0.02))
	var hinge := Props.cylinder(0.022, BODY.x + 0.01, -1.0, 24)
	Props.part(lid, hinge, iron, Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.0, 90.0))


## The gold inside: a loose heap of coins filling the chest and mounding a little above its rim.
func _build_gold() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var coin := Props.cylinder(0.055, 0.012, -1.0, 20)
	coin.material = Props.gold()
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = coin
	multi.instance_count = COINS_IN_CHEST
	var half := Vector2(BODY.x * 0.5 - WALL - 0.06, BODY.z * 0.5 - WALL - 0.06)
	for i in COINS_IN_CHEST:
		var x := rng.randf_range(-half.x, half.x)
		var z := rng.randf_range(-half.y, half.y)
		# A shallow mound: higher in the middle, tapering toward the walls.
		var dome := (1.0 - pow(absf(x) / half.x, 2.0)) * (1.0 - pow(absf(z) / half.y, 2.0))
		var y := 0.3 + 0.17 * dome + rng.randf_range(0.0, 0.025)
		var basis := Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5)))
		multi.set_instance_transform(i, Transform3D(basis, Vector3(x, y, z)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.name = "Gold"
	add_child(node)
	# A few gems on top.
	for spec in [[Color("#e0203a"), Vector3(-0.42, 0.44, 0.17)], [Color("#18b86a"), Vector3(0.36, 0.47, -0.12)], [Color("#2b7bff"), Vector3(0.5, 0.42, 0.2)]]:
		var gem := Props.make_gem(spec[0], 0.045)
		gem.position = spec[1]
		add_child(gem)


func _build_light() -> void:
	light = OmniLight3D.new()
	light.name = "Light"
	light.light_color = LIGHT_COLOUR
	light.omni_range = LIGHT_RANGE
	light.omni_attenuation = 1.3
	light.light_energy = 0.0
	light.light_volumetric_fog_energy = 0.25
	light.shadow_enabled = true
	light.shadow_bias = 0.05
	light.position = Vector3(0.0, 0.43, 0.0)
	add_child(light)
	# The blade of light: a thin, short fan standing on the front edge of the lid.
	rays_material.shader = RAYS
	var fan := QuadMesh.new()
	fan.size = BLADE_SIZE
	fan.center_offset = Vector3(0.0, BLADE_SIZE.y * 0.5, 0.0)
	rays = Props.part(self, fan, rays_material, Vector3(0.0, BODY.y + 0.08, BODY.z * 0.5 + 0.03))
	rays.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rays.visible = false
	glare = Props.halo(self, Color("#ffc24a"), 0.9, 2.2, Vector3(0.0, BODY.y + 0.1, BODY.z * 0.5 + 0.04))
	glare.set_instance_shader_parameter(&"alpha", 0.0)
	bed_glow = Props.halo(self, Color("#ffb83a"), BED_GLOW_SIZE, 1.8, Vector3(0.0, 0.5, 0.0))
	bed_glow.set_instance_shader_parameter(&"alpha", 0.0)
	# The gold light that falls out of the gap: a spot on the front edge, aimed at the floor and the plush.
	fall = SpotLight3D.new()
	fall.name = "Fall"
	fall.light_color = LIGHT_COLOUR
	fall.light_energy = 0.0
	fall.spot_range = FALL_RANGE
	fall.spot_angle = FALL_ANGLE
	fall.spot_angle_attenuation = 0.7
	fall.light_volumetric_fog_energy = 0.0
	fall.position = Vector3(0.0, BODY.y + 0.1, BODY.z * 0.5 + 0.1)
	add_child(fall)
	fall.look_at(to_global(FALL_TARGET), Vector3.UP)


func _build_sparks() -> void:
	sparks = GPUParticles3D.new()
	sparks.name = "Sparks"
	sparks.amount = SPARKS
	sparks.lifetime = 1.4
	sparks.one_shot = true
	sparks.explosiveness = 0.85
	sparks.emitting = false
	sparks.use_fixed_seed = true
	sparks.seed = SEED
	sparks.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 5, 4))
	sparks.position = Vector3(0.0, BODY.y + 0.1, BODY.z * 0.25)
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3(0.0, 1.0, 0.45)
	process.spread = 38.0
	process.initial_velocity_min = 1.2
	process.initial_velocity_max = 3.4
	process.gravity = Vector3(0.0, -2.6, 0.0)
	process.damping_min = 0.6
	process.damping_max = 1.4
	process.scale_min = 0.5
	process.scale_max = 1.6
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(0.5, 0.01, 0.12)
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	process.color_ramp = ramp
	sparks.process_material = process
	var quad := QuadMesh.new()
	quad.size = Vector2(0.075, 0.075)
	var m := ShaderMaterial.new()
	m.shader = Props.GLOW
	m.set_shader_parameter(&"tint", Color("#ffd66e"))
	m.set_shader_parameter(&"power", 1.4)
	quad.material = m
	sparks.draw_pass_1 = quad
	add_child(sparks)


func _process(delta: float) -> void:
	flicker_time += delta
	_apply_spill()


func _apply_spill() -> void:
	if light == null:
		return
	var flicker := 1.0 + FLICKER * sin(flicker_time * FLICKER_RATE)
	# How far the lid has gone past the crack: 0 while it is nearly closed, 1 once it is wide.
	var wide := smoothstep(BLADE_FADE_FROM, BLADE_FADE_TO, lid_degrees)
	light.light_energy = spill * LIGHT_ENERGY * flicker
	var blade := spill * (1.0 - wide)
	rays_material.set_shader_parameter(&"strength", blade * BLADE_STRENGTH)
	rays.visible = blade > 0.001
	glare.set_instance_shader_parameter(&"alpha", blade * 0.45)
	fall.light_energy = spill * lerpf(1.0, 0.4, wide) * FALL_ENERGY * flicker
	bed_glow.set_instance_shader_parameter(&"alpha", spill * wide * BED_GLOW_ALPHA * flicker)


## The lid jumps up a few degrees and drops back with a bounce, as if something inside bumped it.
func bump(degrees: float) -> void:
	if tween != null:
		tween.kill()
	tween = create_tween()
	tween.tween_property(self, "lid_degrees", degrees, BUMP_UP_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "lid_degrees", 0.0, BUMP_DOWN_SECONDS).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## The lid lifts to a narrow gap and stays there.
func crack(degrees: float, seconds: float) -> void:
	if tween != null:
		tween.kill()
	tween = create_tween()
	tween.tween_property(self, "lid_degrees", degrees, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## The light comes up inside the chest, and the rays and the glare with it.
func light_up(seconds: float) -> void:
	var up := create_tween()
	up.tween_property(self, "spill", 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func light_down(seconds: float) -> void:
	var down := create_tween()
	down.tween_property(self, "spill", 0.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## The lid flips wide open.
func flip_open() -> void:
	if tween != null:
		tween.kill()
	tween = create_tween()
	tween.tween_property(self, "lid_degrees", FLIP_DEGREES, FLIP_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Fire the gold sparks once.
func burst() -> void:
	sparks.restart()
	sparks.emitting = true


func reset() -> void:
	if tween != null:
		tween.kill()
	lid_degrees = 0.0
	spill = 0.0
	sparks.emitting = false
