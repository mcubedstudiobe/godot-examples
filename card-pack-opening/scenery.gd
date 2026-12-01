class_name Scenery
extends Node3D
## A cosy game-shop table at night: a warm desk lamp, a few dice, a mug, a rainy window and shelves of boxes with
## fairy lights behind, blurred into bokeh by the camera's depth of field. Built from code with a seeded random
## generator, so it is the same room every run. The table top is y = 0.

const SEED := 20261201
const TABLE_HALF := Vector2(1.45, 1.7)
const TABLE_SHADER := preload("res://table.gdshader")
const WINDOW_SHADER := preload("res://window.gdshader")
const WALL_Z := -3.2

var rng := RandomNumberGenerator.new()
var lamp: Node3D
var key_light := SpotLight3D.new()
var rim_light := DirectionalLight3D.new()
var fill_light := OmniLight3D.new()
var camera_attributes := CameraAttributesPractical.new()


func build() -> void:
	rng.seed = SEED
	_environment()
	_room()
	_table()
	_lamp_and_lights()
	_dice_and_mug()
	_shelves()
	_fairy_lights()


func _environment() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#0c1230")
	sky_material.sky_horizon_color = Color("#2a2a5c")
	sky_material.ground_horizon_color = Color("#2a2340")
	sky_material.ground_bottom_color = Color("#120f20")
	var sky := Sky.new()
	sky.sky_material = sky_material
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#070a1c")
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.tonemap_white = 5.0
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.25
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.ssao_enabled = true
	env.ssao_radius = 0.5
	env.ssao_intensity = 1.4
	env.fog_enabled = true
	env.fog_light_color = Color("#1a1d46")
	env.fog_density = 0.012
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.1
	var holder := WorldEnvironment.new()
	holder.environment = env
	camera_attributes.dof_blur_far_enabled = true
	camera_attributes.dof_blur_far_distance = 4.6
	camera_attributes.dof_blur_far_transition = 2.2
	camera_attributes.dof_blur_amount = 0.12
	holder.camera_attributes = camera_attributes
	add_child(holder)


func _box(size: Vector3, at: Vector3, mat: Material, shadows := true) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var m := Props.part(self, mesh, mat, at)
	if not shadows:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func _room() -> void:
	var wall := Props.material(Color("#1b2652"), 0.9)
	# the back wall, with a hole for the window, made of four slabs
	_box(Vector3(8.0, 6.0, 0.1), Vector3(0.0, 1.0, WALL_Z - 0.3), wall)
	_box(Vector3(14.0, 0.1, 14.0), Vector3(0.0, -0.95, 0.0), Props.material(Color("#0b080c"), 0.9))
	# the window: a glass picture, a frame and a sill
	var glass := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2.1, 1.75)
	glass.mesh = quad
	var win := ShaderMaterial.new()
	win.shader = WINDOW_SHADER
	glass.material_override = win
	glass.position = Vector3(0.9, 1.35, WALL_Z + 0.04)
	add_child(glass)
	var frame := Props.material(Color("#35273a"), 0.5)
	var cx := 0.9
	var cy := 1.35
	_box(Vector3(2.3, 0.1, 0.12), Vector3(cx, cy + 0.9, WALL_Z + 0.06), frame, false)
	_box(Vector3(2.3, 0.1, 0.12), Vector3(cx, cy - 0.9, WALL_Z + 0.06), frame, false)
	_box(Vector3(0.1, 1.9, 0.12), Vector3(cx - 1.1, cy, WALL_Z + 0.06), frame, false)
	_box(Vector3(0.1, 1.9, 0.12), Vector3(cx + 1.1, cy, WALL_Z + 0.06), frame, false)
	_box(Vector3(0.06, 1.8, 0.1), Vector3(cx, cy, WALL_Z + 0.06), frame, false)
	_box(Vector3(2.2, 0.06, 0.1), Vector3(cx, cy + 0.1, WALL_Z + 0.06), frame, false)
	_box(Vector3(2.6, 0.08, 0.24), Vector3(cx, cy - 0.98, WALL_Z + 0.1), frame, false)


func _table() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = TABLE_SHADER
	var top := Props.part(self, Props.rounded_box(Vector3(TABLE_HALF.x * 2.0, 0.08, TABLE_HALF.y * 2.0), 0.025, 10), mat, Vector3(0.0, -0.04, 0.75))
	top.name = "Table"
	var legs := Props.material(Color("#2b1710"), 0.5)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Props.part(self, Props.cylinder(0.05, 0.04, 0.8, 24), legs, Vector3(sx * (TABLE_HALF.x - 0.12), -0.48, 0.75 + sz * (TABLE_HALF.y - 0.12)))


func _lamp_and_lights() -> void:
	lamp = Props.make_lamp()
	lamp.position = Vector3(-1.05, 0.0, -0.62)
	add_child(lamp)
	# The key light is the lamp: a warm spot from the shade over the cards, the pack and the plush.
	key_light.light_color = Color(1.0, 0.76, 0.46)
	key_light.light_energy = 26.0
	key_light.spot_range = 7.0
	key_light.spot_angle = 40.0
	key_light.spot_angle_attenuation = 1.6
	key_light.shadow_enabled = true
	key_light.shadow_bias = 0.03
	key_light.shadow_opacity = 0.5 # the plush's shadow darkens the mat, it does not black it out
	key_light.shadow_blur = 2.5
	key_light.light_specular = 1.2
	add_child(key_light)
	key_light.look_at_from_position(Vector3(-1.05 + 0.38, 0.84, -0.62), Vector3(0.05, 0.1, -0.2), Vector3.UP)
	# A cool rim from the window behind, to pick out the edge of the plush and the cards.
	rim_light.light_color = Color(0.5, 0.65, 1.0)
	rim_light.light_energy = 0.9
	rim_light.shadow_enabled = false
	add_child(rim_light)
	rim_light.look_at_from_position(Vector3.ZERO, Vector3(-0.35, -0.45, 0.8), Vector3.UP)
	# A very soft warm fill from the front, so the plush's face is never lost in shadow.
	fill_light.light_color = Color(1.0, 0.82, 0.66)
	fill_light.light_energy = 3.5
	fill_light.omni_range = 7.0
	add_child(fill_light)
	fill_light.position = Vector3(0.5, 1.5, 3.2)


func _dice_and_mug() -> void:
	var specs := [
		[Vector3(-0.98, 0.0, 0.52), 24.0, Color("#e8483f")],
		[Vector3(-0.82, 0.0, 0.64), -18.0, Color("#3b8cf0")],
		[Vector3(1.12, 0.0, 0.5), 38.0, Color("#f2c230")],
	]
	for s in specs:
		var die := Props.make_die(0.14, s[2], Color("#fffaf0"))
		die.position = s[0] + Vector3(0.0, 0.07, 0.0)
		die.rotation_degrees = Vector3(0.0, s[1], 0.0)
		add_child(die)
	var mug := Props.make_mug(Color("#ff8a5c"))
	mug.position = Vector3(1.12, 0.0, -0.5)
	mug.rotation_degrees = Vector3(0.0, 40.0, 0.0)
	add_child(mug)


func _shelves() -> void:
	var wood := Props.material(Color("#3a2418"), 0.55)
	var x0 := -2.4
	for row in 3:
		var y := 0.55 + float(row) * 0.75
		_box(Vector3(2.6, 0.05, 0.4), Vector3(x0, y, WALL_Z + 0.25), wood)
		var x := x0 - 1.1
		while x < x0 + 1.15:
			var w := rng.randf_range(0.12, 0.26)
			var h := rng.randf_range(0.22, 0.5)
			var colour := Color.from_hsv(rng.randf(), rng.randf_range(0.35, 0.65), rng.randf_range(0.5, 0.85))
			_box(Vector3(w, h, 0.28), Vector3(x + w * 0.5, y + 0.025 + h * 0.5, WALL_Z + 0.25), Props.material(colour, 0.7))
			x += w + rng.randf_range(0.01, 0.05)
	_box(Vector3(0.05, 2.5, 0.4), Vector3(x0 - 1.32, 1.3, WALL_Z + 0.25), wood)
	_box(Vector3(0.05, 2.5, 0.4), Vector3(x0 + 1.32, 1.3, WALL_Z + 0.25), wood)


## Fairy lights strung along the top of the shelves and the window: small glowing beads that the depth of field turns
## into soft round bokeh.
func _fairy_lights() -> void:
	var colours := [Color("#ffc872"), Color("#ff9aa8"), Color("#9fd0ff"), Color("#ffd98f")]
	for i in 34:
		var t := float(i) / 33.0
		var x := lerpf(-3.7, 2.3, t)
		var y := 2.3 - sin(t * PI) * 0.0 + sin(t * TAU * 3.0) * 0.12 - 0.15 * sin(t * PI)
		var bead := Props.part(self, Props.sphere(0.035, 16), Props.material(colours[i % colours.size()], 0.5, 0.0, 9.0), Vector3(x, y, WALL_Z + 0.4))
		bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
