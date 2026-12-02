class_name Fair
extends Node3D
## A county fair's giant-vegetable show on a sunny afternoon: a wooden pad at the top of a ramp, the ramp, a weighing deck with a big dial, and a
## bumper of hay bales at the far end, all in front of a striped show tent hung with bunting and rosettes. Built from code with a seeded random
## generator, so it is the same fair every run.
##
## The lane runs along the x axis from the pad (left) down the ramp to the weighing deck (right); the camera stands on the +z side.
## Everything the pumpkins touch is a StaticBody3D with a box shape; the rest is only to look at.

const SEED := 20261203
const SKY_SHADER := preload("res://sky.gdshader")
const GRASS_SHADER := preload("res://grass.gdshader")
const WOOD_SHADER := preload("res://wood.gdshader")
const STRAW_SHADER := preload("res://straw.gdshader")
const TENT_SHADER := preload("res://tent.gdshader")
const DIAL_SHADER := preload("res://dial.gdshader")
const FONT := preload("res://fonts/LilitaOne-Regular.ttf")

## The lane: where the pad, the ramp and the weighing deck are, and how high.
const PAD_X0 := -3.4
const PAD_X1 := -0.6
const PAD_TOP := 0.95
const RAMP_X1 := 1.8
const DECK_TOP := 0.12
const DECK_X1 := 5.3
const LANE_HALF := 1.0
const PLATE_X := 4.0
const SHOW_Z := -4.4

var rng := RandomNumberGenerator.new()
var clock := 0.0
var flags: Array[MeshInstance3D] = []
var sun: DirectionalLight3D
var scale_dial: WeighScale
## The slope of the ramp in degrees and the unit normal of its surface, for the log.
var ramp_angle := 0.0
var ramp_normal := Vector3.UP


func build() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.seed = SEED
	_environment()
	_lights()
	_ground()
	_lane()
	_weighing_deck()
	_tent()
	_bunting()
	_hay()
	_rosettes()
	_decor_pumpkins()
	_display()
	_far_trees()


func _process(delta: float) -> void:
	clock += delta
	for i in flags.size():
		var f := flags[i]
		f.rotation.x = deg_to_rad(sin(clock * 2.1 + float(i) * 0.9) * 8.0)
		f.rotation.z = deg_to_rad(sin(clock * 1.3 + float(i) * 1.7) * 4.0 + 180.0)


# ---------- the sky, the sun and the glow ----------

func _environment() -> void:
	var sky_material := ShaderMaterial.new()
	sky_material.shader = SKY_SHADER
	var sky := Sky.new()
	sky.sky_material = sky_material
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.8
	env.ambient_light_energy = 0.85
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.72
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.25
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.3
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true
	env.fog_light_color = Color("#bfdff0")
	env.fog_density = 0.004
	env.fog_sky_affect = 0.2
	env.ssao_enabled = true
	env.ssao_radius = 0.5
	env.ssao_intensity = 1.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	env.adjustment_saturation = 1.2
	var holder := WorldEnvironment.new()
	holder.environment = env
	add_child(holder)


## The sun is the key, warm and from the camera's side and a little to the left, so the plushes' faces are lit and the pumpkin's shadow falls
## back and to the right, away from it. A pale blue fill from the right keeps every shadow readable.
func _lights() -> void:
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.93, 0.8)
	sun.light_energy = 2.0
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 18.0
	add_child(sun)
	sun.look_at_from_position(Vector3.ZERO, Vector3(0.38, -0.78, -0.5), Vector3.UP)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.74, 0.85, 1.0)
	fill.light_energy = 0.8
	fill.shadow_enabled = false
	add_child(fill)
	fill.look_at_from_position(Vector3.ZERO, Vector3(-0.4, -0.3, -0.85), Vector3.UP)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(1.0, 0.86, 0.6)
	rim.light_energy = 0.7
	rim.shadow_enabled = false
	add_child(rim)
	rim.look_at_from_position(Vector3.ZERO, Vector3(-0.5, -0.25, 0.8), Vector3.UP)


# ---------- helpers ----------

func _box(size: Vector3, at: Vector3, material: Material, turn := Vector3.ZERO, parent: Node3D = null, shadows := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = at
	m.rotation_degrees = turn
	m.material_override = material
	if not shadows:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent != null else self).add_child(m)
	return m


func _cylinder(top: float, bottom: float, height: float, at: Vector3, material: Material, turn := Vector3.ZERO, parent: Node3D = null, segments := 20) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = segments
	c.rings = 1
	m.mesh = c
	m.position = at
	m.rotation_degrees = turn
	m.material_override = material
	(parent if parent != null else self).add_child(m)
	return m


func _sphere(radius: float, at: Vector3, material: Material, squash := 1.0, parent: Node3D = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0 * squash
	s.radial_segments = 28
	s.rings = 14
	m.mesh = s
	m.position = at
	m.material_override = material
	(parent if parent != null else self).add_child(m)
	return m


func _standard(color: Color, roughness := 0.6, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


func _wood(tint: Color, plank := 0.12, grain := 0.35) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = WOOD_SHADER
	m.set_shader_parameter(&"tint", tint)
	m.set_shader_parameter(&"plank", plank)
	m.set_shader_parameter(&"grain", grain)
	return m


func _straw() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = STRAW_SHADER
	return m


func _canvas(a: Color, b: Color, stripes: float, scallops := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TENT_SHADER
	m.set_shader_parameter(&"colour_a", a)
	m.set_shader_parameter(&"colour_b", b)
	m.set_shader_parameter(&"stripes", stripes)
	m.set_shader_parameter(&"scallops", scallops)
	return m


## A static box the pumpkins can touch. `visible_mesh` is false for a wall that only keeps a pumpkin in its lane.
func _solid(size: Vector3, at: Vector3, turn := Vector3.ZERO, group: StringName = &"") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	body.rotation_degrees = turn
	var material := PhysicsMaterial.new()
	material.friction = 0.5
	material.bounce = 0.05
	body.physics_material_override = material
	if group != &"":
		body.add_to_group(group)
	add_child(body)
	return body


# ---------- the ground ----------

func _ground() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = GRASS_SHADER
	var plane := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(90.0, 70.0)
	plane.mesh = mesh
	plane.position = Vector3(0.0, 0.0, 0.0)
	plane.material_override = mat
	add_child(plane)
	_solid(Vector3(90.0, 1.0, 70.0), Vector3(0.0, -0.5, 0.0))
	# A trodden ring of straw and sawdust round the lane, where the whole village has walked.
	var dust := _standard(Color("#c9a76a"), 0.98)
	var ring := _cylinder(1.0, 1.0, 0.012, Vector3(1.3, 0.006, -0.1), dust, Vector3.ZERO, null, 48)
	ring.scale = Vector3(7.6, 1.0, 2.5)
	var path := _standard(Color("#b79a68"), 0.98)
	for i in 10:
		var disc := _cylinder(0.5, 0.52, 0.014, Vector3(-8.0 + float(i) * 2.0, 0.008, 2.4 + rng.randf_range(-0.2, 0.25)), path, Vector3.ZERO, null, 20)
		disc.scale = Vector3(1.3, 1.0, 0.7)


# ---------- the lane: pad, ramp and weighing deck ----------

func _lane() -> void:
	var boards := _wood(Color(0.7, 0.5, 0.3), 0.14, 0.4)
	var dark := _wood(Color(0.45, 0.3, 0.18), 0.2, 0.3)
	var paint := _wood(Color(0.78, 0.2, 0.18), 0.5, 0.15)
	var width := LANE_HALF * 2.0
	# The pad: a plank platform on posts at the top of the ramp.
	var pad_len := PAD_X1 - PAD_X0
	_solid(Vector3(pad_len, 0.2, width), Vector3((PAD_X0 + PAD_X1) * 0.5, PAD_TOP - 0.1, 0.0))
	_box(Vector3(pad_len, 0.2, width), Vector3((PAD_X0 + PAD_X1) * 0.5, PAD_TOP - 0.1, 0.0), boards)
	for px: float in [PAD_X0 + 0.15, (PAD_X0 + PAD_X1) * 0.5, PAD_X1 - 0.15]:
		for pz: float in [-LANE_HALF + 0.12, LANE_HALF - 0.12]:
			_box(Vector3(0.18, PAD_TOP - 0.2, 0.18), Vector3(px, (PAD_TOP - 0.2) * 0.5, pz), dark)
	_box(Vector3(pad_len, 0.1, 0.1), Vector3((PAD_X0 + PAD_X1) * 0.5, 0.5, LANE_HALF - 0.12), dark, Vector3.ZERO, null, false)
	_box(Vector3(pad_len, 0.1, 0.1), Vector3((PAD_X0 + PAD_X1) * 0.5, 0.5, -LANE_HALF + 0.12), dark, Vector3.ZERO, null, false)
	# Steps up at the back of the pad, so the farmer's feet are on something.
	_box(Vector3(0.5, 0.5, width * 0.7), Vector3(PAD_X0 - 0.25, 0.25, 0.0), boards)
	_box(Vector3(0.5, 0.25, width * 0.7), Vector3(PAD_X0 - 0.75, 0.125, 0.0), boards)
	# The ramp: a thick plank slope from the pad's edge down to the weighing deck.
	var dx := RAMP_X1 - PAD_X1
	var dy := PAD_TOP - DECK_TOP
	var length := sqrt(dx * dx + dy * dy)
	var angle := atan2(dy, dx)
	ramp_angle = rad_to_deg(angle)
	ramp_normal = Vector3(sin(angle), cos(angle), 0.0)
	var mid := Vector3((PAD_X1 + RAMP_X1) * 0.5, (PAD_TOP + DECK_TOP) * 0.5, 0.0) - ramp_normal * 0.1
	_solid(Vector3(length, 0.2, width), mid, Vector3(0.0, 0.0, -ramp_angle))
	_box(Vector3(length, 0.2, width), mid, boards, Vector3(0.0, 0.0, -ramp_angle))
	# Cleats across the ramp every half metre: they show the slope and the way the boards run.
	for i in 6:
		var t := (float(i) + 0.5) / 6.0
		var at := Vector3(lerpf(PAD_X1, RAMP_X1, t), lerpf(PAD_TOP, DECK_TOP, t), 0.0) + ramp_normal * 0.012
		_box(Vector3(0.06, 0.025, width * 0.98), at, dark, Vector3(0.0, 0.0, -ramp_angle), null, false)
	# Side boards: a painted rail along the far side, tall enough to stop a pumpkin; a low curb on the near side so the pumpkin is never hidden.
	var far_mid := mid + Vector3(0.0, 0.0, -LANE_HALF + 0.04) + ramp_normal * 0.28
	_box(Vector3(length, 0.34, 0.08), far_mid, paint, Vector3(0.0, 0.0, -ramp_angle))
	var near_mid := mid + Vector3(0.0, 0.0, LANE_HALF - 0.04) + ramp_normal * 0.18
	_box(Vector3(length, 0.1, 0.08), near_mid, paint, Vector3(0.0, 0.0, -ramp_angle))
	for i in 5:
		var t := float(i) / 4.0
		var post_base := Vector3(lerpf(PAD_X1, RAMP_X1, t), lerpf(PAD_TOP, DECK_TOP, t), 0.0)
		_box(Vector3(0.1, 0.5, 0.1), post_base + Vector3(0.0, 0.2, -LANE_HALF + 0.04), dark)
	# Invisible walls that keep a pumpkin in the lane: they stand a little taller than the curb and have no mesh.
	_solid(Vector3(DECK_X1 - PAD_X0 + 0.5, 2.0, 0.1), Vector3((PAD_X0 + DECK_X1) * 0.5, 1.4, -LANE_HALF - 0.05))
	_solid(Vector3(DECK_X1 - PAD_X0 + 0.5, 2.0, 0.1), Vector3((PAD_X0 + DECK_X1) * 0.5, 1.4, LANE_HALF + 0.05))
	_solid(Vector3(0.2, 2.0, width), Vector3(PAD_X0 - 0.1, PAD_TOP + 0.8, 0.0))


func _weighing_deck() -> void:
	var boards := _wood(Color(0.7, 0.5, 0.3), 0.14, 0.4)
	var dark := _wood(Color(0.45, 0.3, 0.18), 0.2, 0.3)
	var iron := _standard(Color("#2e3238"), 0.45, 0.8)
	var brass := _standard(Color("#d9a63b"), 0.3, 0.9)
	var width := LANE_HALF * 2.0
	var deck_len := DECK_X1 - RAMP_X1
	_solid(Vector3(deck_len, 0.3, width), Vector3((RAMP_X1 + DECK_X1) * 0.5, DECK_TOP - 0.15, 0.0))
	_box(Vector3(deck_len, DECK_TOP, width), Vector3((RAMP_X1 + DECK_X1) * 0.5, DECK_TOP * 0.5, 0.0), boards)
	# The weighing plate: a steel plate set into the deck with a brass edge and rivets.
	var plate := _box(Vector3(1.9, 0.03, width * 0.94), Vector3(PLATE_X, DECK_TOP + 0.012, 0.0), iron, Vector3.ZERO, null, false)
	_box(Vector3(2.0, 0.025, width * 0.99), Vector3(PLATE_X, DECK_TOP + 0.004, 0.0), brass, Vector3.ZERO, null, false)
	for ix in 6:
		for sz: float in [-1.0, 1.0]:
			_cylinder(0.025, 0.025, 0.012, Vector3(PLATE_X - 0.82 + float(ix) * 0.33, DECK_TOP + 0.03, sz * (width * 0.94 * 0.5 - 0.07)), brass, Vector3.ZERO, plate, 8)
	# A near-side curb and a far-side rail along the deck, like the ramp's.
	var paint := _wood(Color(0.78, 0.2, 0.18), 0.5, 0.15)
	_box(Vector3(deck_len, 0.1, 0.08), Vector3((RAMP_X1 + DECK_X1) * 0.5, DECK_TOP + 0.05, LANE_HALF - 0.04), paint)
	_box(Vector3(deck_len, 0.34, 0.08), Vector3((RAMP_X1 + DECK_X1) * 0.5, DECK_TOP + 0.17, -LANE_HALF + 0.04), paint)
	# The bumper at the far end: a beam on two posts, with bales behind it.
	var stop := _solid(Vector3(0.3, 0.7, width), Vector3(DECK_X1 + 0.15, DECK_TOP + 0.35, 0.0), Vector3.ZERO, &"stop")
	_box(Vector3(0.3, 0.7, width), Vector3.ZERO, dark, Vector3.ZERO, stop)
	var bale_mat := _straw()
	for i in 2:
		_box(Vector3(0.9, 0.5, 0.9), Vector3(DECK_X1 + 0.9, 0.25 + 0.5 * float(i), -0.45 + 0.9 * float(i) * 0.0), bale_mat, Vector3(0.0, 90.0, 0.0))
		_box(Vector3(0.9, 0.5, 0.9), Vector3(DECK_X1 + 0.9, 0.25 + 0.5 * float(i), 0.5), bale_mat, Vector3(0.0, 90.0, 0.0))
	# The dial: a cast-iron column behind the plate with a big round face on top.
	scale_dial = WeighScale.new()
	scale_dial.position = Vector3(PLATE_X + 0.2, DECK_TOP, -LANE_HALF - 0.55)
	add_child(scale_dial)
	scale_dial.build(iron, brass, DIAL_SHADER)
	# The weighing area: an Area3D over the plate that adds up what is lying on it.
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.9, 0.9, width * 0.94)
	shape.shape = box
	area.add_child(shape)
	area.position = Vector3(PLATE_X, DECK_TOP + 0.45, 0.0)
	add_child(area)
	scale_dial.area = area


# ---------- the show tent, the bunting and the rosettes ----------

func _tent() -> void:
	var red := Color("#b3343a")
	var cream := Color("#ecdcb8")
	var wall := _canvas(red, cream, 34.0)
	var back := MeshInstance3D.new()
	var back_quad := QuadMesh.new()
	back_quad.size = Vector2(30.0, 3.0)
	back.mesh = back_quad
	back.material_override = wall
	back.position = Vector3(1.0, 1.5, SHOW_Z)
	add_child(back)
	var valance := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(30.0, 0.55)
	valance.mesh = quad
	valance.material_override = _canvas(red, cream, 34.0, 34.0)
	valance.position = Vector3(1.0, 3.0, SHOW_Z + 0.35)
	add_child(valance)
	# The roof: a long slope back and up, so the sky above the tent is clear of its ridge.
	var roof := MeshInstance3D.new()
	var roof_quad := QuadMesh.new()
	roof_quad.size = Vector2(30.0, 2.2)
	roof.mesh = roof_quad
	roof.material_override = _canvas(cream, red, 34.0)
	roof.position = Vector3(1.0, 3.75, SHOW_Z - 0.55)
	roof.rotation_degrees = Vector3(-32.0, 0.0, 0.0)
	add_child(roof)
	var pole := _wood(Color(0.92, 0.9, 0.84), 0.5, 0.1)
	for px: float in [-11.5, 13.5]:
		_cylinder(0.06, 0.07, 3.4, Vector3(px, 1.7, SHOW_Z + 0.5), pole)
		_sphere(0.1, Vector3(px, 3.45, SHOW_Z + 0.5), _standard(Color("#d9a63b"), 0.3, 0.8))
	# The show's name, on a painted board hung from the valance.
	var board := _wood(Color(0.2, 0.42, 0.28), 0.6, 0.1)
	_box(Vector3(6.4, 0.9, 0.08), Vector3(0.3, 2.2, SHOW_Z + 0.4), board)
	_box(Vector3(6.6, 0.1, 0.1), Vector3(0.3, 2.67, SHOW_Z + 0.4), _standard(Color("#d9a63b"), 0.4, 0.7))
	_box(Vector3(6.6, 0.1, 0.1), Vector3(0.3, 1.73, SHOW_Z + 0.4), _standard(Color("#d9a63b"), 0.4, 0.7))
	var label := Label3D.new()
	label.text = "GIANT VEGETABLE SHOW"
	label.font = FONT
	label.font_size = 150
	label.pixel_size = 0.0047
	label.modulate = Color("#ffe27a")
	label.outline_modulate = Color("#3a1d08")
	label.outline_size = 22
	label.position = Vector3(0.3, 2.2, SHOW_Z + 0.46)
	label.shaded = false
	add_child(label)


func _bunting() -> void:
	var rope := _standard(Color("#4b3a26"), 0.9)
	var colours := [Color("#ff6b57"), Color("#ffd447"), Color("#4fc2a0"), Color("#5a9cf0"), Color("#ff8fc2")]
	var lines := [
		[Vector3(-11.5, 3.3, SHOW_Z + 0.5), Vector3(13.5, 3.3, SHOW_Z + 0.5), 0.55],
	]
	for line: Array in lines:
		var a: Vector3 = line[0]
		var b: Vector3 = line[1]
		var sag: float = line[2]
		var count := 34
		var prev := a
		for i in count:
			var t := float(i + 1) / float(count + 1)
			var at := a.lerp(b, t) + Vector3(0.0, -sin(t * PI) * sag, 0.0)
			var seg := at - prev
			var cord := _cylinder(0.008, 0.008, seg.length(), prev + seg * 0.5, rope)
			cord.look_at_from_position(prev + seg * 0.5, at, Vector3.UP)
			cord.rotate_object_local(Vector3.RIGHT, PI * 0.5)
			prev = at
			var flag := MeshInstance3D.new()
			var tri := PrismMesh.new()
			tri.size = Vector3(0.32, 0.4, 0.015)
			tri.left_to_right = 0.5
			flag.mesh = tri
			flag.material_override = _standard(colours[(i + count) % colours.size()], 0.8)
			flag.position = at + Vector3(0.0, -0.2, 0.0)
			flag.rotation_degrees = Vector3(0.0, 0.0, 180.0)
			add_child(flag)
			flags.append(flag)


## Hay bales: a stack at each side of the lane's back, and a few in the foreground corners, turned a little off true.
func _hay() -> void:
	var bale_mat := _straw()
	var spots := [
		[Vector3(-4.6, 0.25, -2.0), 8.0, 0], [Vector3(-4.6, 0.75, -2.0), -4.0, 0], [Vector3(-4.7, 0.25, -1.1), 0.0, 0],
		[Vector3(7.3, 0.25, -2.2), 6.0, 0], [Vector3(7.3, 0.75, -2.2), -9.0, 0], [Vector3(7.2, 0.25, -1.2), 12.0, 0],
		[Vector3(0.6, 0.25, -3.2), 2.0, 0], [Vector3(1.6, 0.25, -3.3), -7.0, 0], [Vector3(1.1, 0.75, -3.25), 5.0, 0],
		[Vector3(-1.4, 0.25, -3.1), 5.0, 0], [Vector3(-2.4, 0.25, -3.0), -3.0, 0],
		[Vector3(-5.6, 0.25, 2.2), 14.0, 0], [Vector3(6.4, 0.25, 2.6), -11.0, 0],
	]
	for s: Array in spots:
		var bale := _box(Vector3(0.9, 0.5, 0.55), s[0], bale_mat, Vector3(0.0, s[1], 0.0))
		bale.rotation_degrees.y += 90.0 if int(absf(s[0].x)) % 2 == 0 else 0.0
		bale.scale = Vector3(1.0, 1.0, 1.0)


## Prize rosettes: three on a board by the tent, one pinned to each of two hay bales in front of it.
func _rosettes() -> void:
	var board := _wood(Color(0.55, 0.36, 0.2), 0.4, 0.3)
	_box(Vector3(2.1, 1.1, 0.06), Vector3(9.1, 1.55, SHOW_Z + 0.5), board)
	var colours := [Color("#1d5fd6"), Color("#d92b2b"), Color("#f2c21b")]
	for i in 3:
		var r := Rosette.build(colours[i], 0.26 if i == 0 else 0.22)
		r.position = Vector3(8.4 + float(i) * 0.7, 1.55 + (0.12 if i == 0 else 0.0), SHOW_Z + 0.56)
		add_child(r)


## Pumpkins of all sizes on the hay bales and along the fence, so the fair is full of them.
func _decor_pumpkins() -> void:
	var skin := PumpkinMesh.skin_material()
	var stem := PumpkinMesh.stem_material()
	var spots := [
		[Vector3(0.6, 0.78, -3.2), 0.3, 20.0], [Vector3(1.6, 0.78, -3.3), 0.24, 80.0], [Vector3(1.1, 1.28, -3.25), 0.27, 150.0],
		[Vector3(-1.4, 0.78, -3.1), 0.27, 10.0], [Vector3(-2.4, 0.76, -3.0), 0.22, 60.0],
		[Vector3(-5.1, 0.28, 2.4), 0.3, 40.0], [Vector3(-4.5, 0.2, 2.7), 0.2, 120.0], [Vector3(6.0, 0.28, 2.5), 0.3, 200.0], [Vector3(6.6, 0.2, 2.8), 0.2, 300.0],
	]
	for s: Array in spots:
		var radius: float = s[1]
		var node := Node3D.new()
		node.position = s[0]
		node.rotation_degrees.y = s[2]
		var body := MeshInstance3D.new()
		body.mesh = PumpkinMesh.whole(radius)
		body.material_override = skin
		body.scale = Vector3(1.0, 0.82, 1.0)
		node.add_child(body)
		var stalk := MeshInstance3D.new()
		stalk.mesh = PumpkinMesh.stem(radius)
		stalk.material_override = stem
		stalk.position = Vector3(0.0, radius * 0.72, 0.0)
		node.add_child(stalk)
		add_child(node)


## Other giant vegetables on the display table behind: a cabbage, a marrow and a carrot, with their ribbons.
func _display() -> void:
	var cloth := _canvas(Color("#f6ecd2"), Color("#e9d9ab"), 8.0)
	var table_at := Vector3(-6.4, 0.0, -2.9)
	_box(Vector3(3.0, 0.08, 1.1), table_at + Vector3(0.0, 0.8, 0.0), _wood(Color(0.8, 0.62, 0.4), 0.2, 0.3))
	for lx: float in [-1.35, 1.35]:
		for lz: float in [-0.45, 0.45]:
			_box(Vector3(0.1, 0.8, 0.1), table_at + Vector3(lx, 0.4, lz), _wood(Color(0.5, 0.35, 0.2), 0.2, 0.3))
	_box(Vector3(3.1, 0.3, 1.2), table_at + Vector3(0.0, 0.7, 0.0), cloth, Vector3.ZERO, null, false)
	var green := _standard(Color("#6fb544"), 0.7)
	var leaf := _standard(Color("#8bd05a"), 0.7)
	var cabbage := _sphere(0.4, table_at + Vector3(-0.9, 1.25, 0.0), green, 0.85)
	for i in 6:
		var a := TAU * float(i) / 6.0
		var l := _sphere(0.3, table_at + Vector3(-0.9 + cos(a) * 0.27, 1.12, sin(a) * 0.27), leaf, 0.55)
		l.rotation = Vector3(sin(a) * 0.5, 0.0, -cos(a) * 0.5)
	cabbage.scale = Vector3(1.0, 1.0, 1.0)
	var marrow := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.22
	capsule.height = 1.15
	marrow.mesh = capsule
	marrow.material_override = _standard(Color("#4f8f3a"), 0.45)
	marrow.position = table_at + Vector3(0.15, 1.1, 0.1)
	marrow.rotation_degrees = Vector3(0.0, 20.0, 90.0)
	add_child(marrow)
	var carrot := _cylinder(0.02, 0.2, 1.1, table_at + Vector3(1.0, 1.1, 0.05), _standard(Color("#f28a1e"), 0.55), Vector3(0.0, 0.0, 78.0))
	for i in 4:
		var frond := _sphere(0.12, table_at + Vector3(0.45 + float(i) * 0.02, 1.2 + float(i % 2) * 0.05, 0.05 + float(i - 2) * 0.05), leaf, 1.6)
		frond.rotation_degrees = Vector3(0.0, 0.0, 70.0)
	carrot.scale = Vector3(1.0, 1.0, 1.0)
	var r := Rosette.build(Color("#f2c21b"), 0.2)
	r.position = table_at + Vector3(-0.1, 0.95, 0.62)
	add_child(r)


## A hedge and some round trees far behind the tent, in the haze, so the sky has a skyline.
func _far_trees() -> void:
	var haze := _standard(Color("#79ab72"), 0.95)
	for i in 16:
		var x := -26.0 + float(i) * 3.6 + rng.randf_range(-0.8, 0.8)
		var r := rng.randf_range(2.2, 3.4)
		var t := _sphere(r, Vector3(x, r * 0.8, -17.0 + rng.randf_range(-2.0, 2.0)), haze, 0.9)
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
