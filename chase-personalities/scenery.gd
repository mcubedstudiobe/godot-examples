class_name Scenery
extends Node3D
## The market square's looks: cobbles, townhouses with rooftops and chimneys, striped stalls with goods on their counters,
## crates and barrels, a fountain, bunting, lamp posts, the sky and the lights. Every place a plush can touch comes from
## plaza.gd; this script only dresses it, so the pictures and the paths cannot drift apart.

const COBBLE := preload("res://cobble.gdshader")
const AWNING := preload("res://awning.gdshader")
const PLASTER := preload("res://plaster.gdshader")
const TILES := preload("res://tiles.gdshader")
const WOOD := preload("res://wood.gdshader")
const WATER := preload("res://water.gdshader")
const STALL_COLOURS: Array[Color] = [Color(0.9, 0.18, 0.2), Color(0.16, 0.45, 0.85), Color(0.2, 0.62, 0.36), Color(0.95, 0.68, 0.12)]
const WALL_COLOURS: Array[Color] = [
	Color(0.93, 0.78, 0.55), Color(0.86, 0.56, 0.45), Color(0.62, 0.78, 0.74), Color(0.95, 0.88, 0.7), Color(0.78, 0.64, 0.78), Color(0.9, 0.7, 0.4),
]
const SHUTTER_COLOURS: Array[Color] = [Color(0.2, 0.42, 0.55), Color(0.5, 0.2, 0.22), Color(0.24, 0.45, 0.3), Color(0.3, 0.3, 0.5)]
const FRUIT: Array[Color] = [Color(0.85, 0.15, 0.12), Color(0.95, 0.75, 0.1), Color(0.35, 0.65, 0.2), Color(0.95, 0.45, 0.1)]
const FLOWERS: Array[Color] = [Color(0.95, 0.35, 0.5), Color(1.0, 0.85, 0.25), Color(0.95, 0.95, 0.95), Color(0.65, 0.4, 0.9), Color(1.0, 0.5, 0.2)]
const CANOPY_FRONT := 2.4
const CANOPY_BACK := 1.75
const COUNTER_HEIGHT := 1.0

var rng := RandomNumberGenerator.new()
var water_material := ShaderMaterial.new()
var clock := 0.0


func build() -> void:
	rng.seed = 20261201
	_environment()
	_lights()
	_ground()
	_buildings()
	for i in Plaza.STALLS.size():
		_stall(Plaza.STALLS[i], i)
	for c in Plaza.CRATES:
		_crate(c)
	for b in Plaza.BARRELS:
		_barrel(b)
	_fountain()
	_planters()
	_lamps()
	_bunting()


func _process(delta: float) -> void:
	clock += delta
	water_material.set_shader_parameter(&"clock", clock)


# ---------- materials and little builders ----------

func _wood(tone: Color, plank := 0.22) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = WOOD
	m.set_shader_parameter(&"tone", tone)
	m.set_shader_parameter(&"plank", plank)
	return m


func _plain(colour: Color, rough := 0.7, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.metallic = metal
	return m


func _box(parent: Node3D, at: Vector3, size: Vector3, material: Material, shadow := true) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material
	mesh.position = at
	if not shadow:
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return mesh


func _ball(parent: Node3D, at: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 16
	sphere.rings = 8
	mesh.mesh = sphere
	mesh.material_override = material
	mesh.position = at
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return mesh


# ---------- sky and light ----------

func _environment() -> void:
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color(0.32, 0.58, 0.95)
	sky.sky_horizon_color = Color(0.78, 0.88, 0.98)
	sky.ground_horizon_color = Color(0.78, 0.84, 0.88)
	sky.ground_bottom_color = Color(0.55, 0.58, 0.6)
	sky.sky_energy_multiplier = 1.0
	var sky_resource := Sky.new()
	sky_resource.sky_material = sky
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky_resource
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.15
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.4
	env.fog_enabled = true
	env.fog_light_color = Color(0.82, 0.87, 0.93)
	env.fog_density = 0.0035
	var holder := WorldEnvironment.new()
	holder.environment = env
	add_child(holder)


func _lights() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = Color(1.0, 0.93, 0.8)
	sun.light_energy = 1.5
	sun.rotation_degrees = Vector3(-58.0, 24.0, 0.0)
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.directional_shadow_max_distance = 45.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.name = "Fill"
	fill.light_color = Color(0.62, 0.76, 1.0)
	fill.light_energy = 0.45
	fill.rotation_degrees = Vector3(-38.0, -150.0, 0.0)
	fill.shadow_enabled = false
	add_child(fill)
	var rim := DirectionalLight3D.new()
	rim.name = "Rim"
	rim.light_color = Color(1.0, 0.82, 0.6)
	rim.light_energy = 0.9
	rim.rotation_degrees = Vector3(-24.0, 175.0, 0.0)
	rim.shadow_enabled = false
	add_child(rim)


# ---------- ground and houses ----------

func _ground() -> void:
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60.0, 44.0)
	mesh.mesh = plane
	var m := ShaderMaterial.new()
	m.shader = COBBLE
	m.set_shader_parameter(&"ring_centre", Vector2(Plaza.FOUNTAIN.x, Plaza.FOUNTAIN.y))
	mesh.material_override = m
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


## A gable roof: two sloped sides meeting at a ridge along the box's longer way, as one mesh with tile UVs.
func _roof(parent: Node3D, base: Vector3, size: Vector3, along_x: bool, tone: Color) -> void:
	var half := size * 0.5
	var run := half.z if along_x else half.x
	var long := half.x if along_x else half.z
	var rise := size.y
	var overhang := 0.35
	var m := ShaderMaterial.new()
	m.shader = TILES
	m.set_shader_parameter(&"tone", tone)
	for side in [-1.0, 1.0]:
		var quad := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		var slope := sqrt((run + overhang) * (run + overhang) + rise * rise)
		plane.size = Vector2((long + overhang) * 2.0, slope)
		quad.mesh = plane
		quad.material_override = m
		var tilt := atan2(rise, run + overhang)
		quad.position = base + Vector3(0.0, rise * 0.5, 0.0)
		if along_x:
			quad.position.z += side * (run + overhang) * 0.5
			quad.rotation = Vector3(-side * tilt, 0.0, 0.0)
		else:
			quad.position.x += side * (run + overhang) * 0.5
			quad.rotation = Vector3(0.0, PI * 0.5, side * tilt)
		parent.add_child(quad)

	# Gable ends, so the roof is a closed solid from the side.
	var end_material := _plain(Color(0.85, 0.72, 0.55), 0.9)
	var prism := PrismMesh.new()
	prism.left_to_right = 0.5
	prism.size = Vector3(run * 2.0, rise, 0.1)
	for end in [-1.0, 1.0]:
		var gable := MeshInstance3D.new()
		gable.mesh = prism
		gable.material_override = end_material
		gable.position = base + Vector3(0.0, rise * 0.5, 0.0)
		if along_x:
			gable.position.x += end * long
		else:
			gable.position.z += end * long
			gable.rotation.y = PI * 0.5
		parent.add_child(gable)


func _house(centre: Vector3, size: Vector3, facing: int, wall: Color, shutter: Color, roof: Color) -> void:
	var root := Node3D.new()
	root.position = centre
	add_child(root)
	var m := ShaderMaterial.new()
	m.shader = PLASTER
	m.set_shader_parameter(&"wall", wall)
	m.set_shader_parameter(&"shutter", shutter)
	m.set_shader_parameter(&"floors", floorf(size.y / 2.6))
	m.set_shader_parameter(&"box_height", size.y)
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	body.mesh = box
	body.material_override = m
	# The shader reads the box in its own space with y from the ground, so lift the mesh inside a shifted parent.
	body.position = Vector3(0.0, size.y * 0.5, 0.0)
	root.add_child(body)
	var along_x := facing == 0
	_roof(root, Vector3(0.0, size.y, 0.0), Vector3(size.x, 1.8 + size.z * 0.12, size.z), along_x, roof)
	# A chimney or two.
	for k in 2:
		var chimney_at := Vector3(rng.randf_range(-0.35, 0.35) * size.x, size.y + 1.5, rng.randf_range(-0.2, 0.2) * size.z)
		_box(root, chimney_at, Vector3(0.7, 2.2, 0.7), _plain(Color(0.62, 0.38, 0.3), 0.9))
		_box(root, chimney_at + Vector3(0.0, 1.15, 0.0), Vector3(0.9, 0.16, 0.9), _plain(Color(0.4, 0.38, 0.38), 0.8))


func _buildings() -> void:
	var north_x := -13.0
	var i := 0
	while north_x < 14.0:
		var w := rng.randf_range(5.2, 6.8)
		var h := rng.randf_range(5.5, 7.0)
		_house(Vector3(north_x + w * 0.5, 0.0, -Plaza.HALF.y - 3.4), Vector3(w, h, 5.6), 0, WALL_COLOURS[i % WALL_COLOURS.size()],
				SHUTTER_COLOURS[(i + 1) % SHUTTER_COLOURS.size()], Color(0.72, 0.31, 0.2).lerp(Color(0.6, 0.25, 0.18), rng.randf()))
		north_x += w + 0.15
		i += 1
	for side in [-1.0, 1.0]:
		var z := -Plaza.HALF.y - 1.0
		while z < Plaza.HALF.y + 4.0:
			var d := rng.randf_range(5.0, 6.4)
			var h := rng.randf_range(4.2, 5.6)
			_house(Vector3(side * (Plaza.HALF.x + 6.2), 0.0, z + d * 0.5), Vector3(5.6, h, d), 1, WALL_COLOURS[(i + 2) % WALL_COLOURS.size()],
					SHUTTER_COLOURS[i % SHUTTER_COLOURS.size()], Color(0.74, 0.34, 0.22))
			z += d + 0.15
			i += 1


# ---------- stalls and what is on them ----------

func _stall(rect: Vector4, index: int) -> void:
	var root := Node3D.new()
	root.position = Vector3(rect.x, 0.0, rect.y)
	add_child(root)
	var w := rect.z
	var d := rect.w
	var colour := STALL_COLOURS[index % STALL_COLOURS.size()]
	var wood := _wood(Color(0.52, 0.34, 0.2))
	# The counter, with a darker front panel.
	_box(root, Vector3(0.0, COUNTER_HEIGHT * 0.5, 0.0), Vector3(w - 0.2, COUNTER_HEIGHT, d - 0.5), wood)
	_box(root, Vector3(0.0, COUNTER_HEIGHT + 0.03, 0.0), Vector3(w - 0.05, 0.07, d - 0.35), _wood(Color(0.62, 0.42, 0.24), 0.3))
	# Four posts.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var top := CANOPY_FRONT if sz > 0.0 else CANOPY_BACK
			_box(root, Vector3(sx * (w * 0.5 - 0.06), top * 0.5, sz * (d * 0.5 - 0.06)), Vector3(0.1, top, 0.1), wood)
	# The canopy: slopes down toward the back, so it hides little behind it. Stripes run front to back.
	var cloth := ShaderMaterial.new()
	cloth.shader = AWNING
	cloth.set_shader_parameter(&"stripe_a", colour)
	cloth.set_shader_parameter(&"stripes", maxf(roundf(w * 1.6), 6.0))
	var roof := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	var run := d + 0.4
	var drop := CANOPY_FRONT - CANOPY_BACK
	plane.size = Vector2(w + 0.3, sqrt(run * run + drop * drop))
	roof.mesh = plane
	roof.material_override = cloth
	roof.position = Vector3(0.0, (CANOPY_FRONT + CANOPY_BACK) * 0.5 + 0.05, 0.0)
	roof.rotation = Vector3(atan2(drop, run), 0.0, 0.0)
	root.add_child(roof)
	var valance_material := cloth.duplicate() as ShaderMaterial
	valance_material.set_shader_parameter(&"scallop", 1.0)
	var valance := MeshInstance3D.new()
	var strip := QuadMesh.new()
	strip.size = Vector2(w + 0.3, 0.34)
	valance.mesh = strip
	valance.material_override = valance_material
	valance.position = Vector3(0.0, CANOPY_FRONT - 0.12, d * 0.5 + 0.22)
	root.add_child(valance)
	_goods(root, w, d, index)


## Goods along the top of a counter: loaves and baskets on the bakery's, fruit and flowers on the others.
func _goods(root: Node3D, w: float, d: float, index: int) -> void:
	var y := COUNTER_HEIGHT + 0.08
	var n := int(w / 0.55)
	for k in n:
		var x := -w * 0.5 + 0.4 + k * (w - 0.8) / maxf(n - 1, 1)
		if index == 0:
			var loaf := Gear.make_loaf()
			loaf.scale = Vector3.ONE * 0.8
			loaf.position = Vector3(x, y + 0.08, 0.15 * sin(k * 2.3))
			loaf.rotation_degrees = Vector3(0.0, 20.0 * sin(k * 1.7), 0.0)
			root.add_child(loaf)
		else:
			_ball(root, Vector3(x, y + 0.12, -0.1 + 0.2 * sin(k * 1.9)), 0.12, _plain(FRUIT[(k + index) % FRUIT.size()], 0.45))
			_ball(root, Vector3(x + 0.18, y + 0.09, 0.2), 0.1, _plain(FRUIT[(k + index + 1) % FRUIT.size()], 0.45))


func _crate(rect: Vector4) -> void:
	var root := Node3D.new()
	root.position = Vector3(rect.x, 0.0, rect.y)
	add_child(root)
	_box(root, Vector3(0.0, Plaza.CRATE_HEIGHT * 0.5, 0.0), Vector3(rect.z, Plaza.CRATE_HEIGHT, rect.w), _wood(Color(0.58, 0.4, 0.22), 0.28))
	var tone := rng.randi() % FRUIT.size()
	for k in 7:
		var a := rng.randf() * TAU
		var r := rng.randf() * minf(rect.z, rect.w) * 0.3
		_ball(root, Vector3(cos(a) * r, Plaza.CRATE_HEIGHT + 0.08, sin(a) * r), 0.16, _plain(FRUIT[(tone + k % 2) % FRUIT.size()], 0.45))


func _barrel(b: Vector3) -> void:
	var root := Node3D.new()
	root.position = Vector3(b.x, 0.0, b.y)
	add_child(root)
	var h := Plaza.BARREL_HEIGHT
	var r := b.z
	var profile := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(r * 0.85, 0.0), Vector2(r * 0.96, h * 0.2), Vector2(r * 1.04, h * 0.5), Vector2(r * 0.96, h * 0.8),
		Vector2(r * 0.85, h), Vector2(0.0, h),
	])
	var body := MeshInstance3D.new()
	body.mesh = Lathe.mesh(profile, 28, true)
	body.material_override = _wood(Color(0.5, 0.32, 0.18), 0.12)
	root.add_child(body)
	for hoop in [0.18, 0.5, 0.82]:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		var rr: float = r * (0.85 + 0.19 * (1.0 - absf(hoop - 0.5) * 2.0 * 0.85))
		torus.inner_radius = rr - 0.02
		torus.outer_radius = rr + 0.025
		torus.rings = 28
		torus.ring_segments = 8
		ring.mesh = torus
		ring.material_override = _plain(Color(0.2, 0.2, 0.22), 0.5, 0.6)
		ring.position = Vector3(0.0, h * hoop, 0.0)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(ring)
	_ball(root, Vector3(0.0, h - 0.02, 0.0), r * 0.82, _plain(Color(0.35, 0.22, 0.12), 0.9)).scale = Vector3(1.0, 0.08, 1.0)


# ---------- the fountain ----------

func _fountain() -> void:
	var root := Node3D.new()
	root.position = Vector3(Plaza.FOUNTAIN.x, 0.0, Plaza.FOUNTAIN.y)
	add_child(root)
	var r := Plaza.FOUNTAIN.z
	var stone := _plain(Color(0.78, 0.74, 0.68), 0.78)
	var basin := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(r, 0.0), Vector2(r * 1.02, Plaza.FOUNTAIN_HEIGHT * 0.9), Vector2(r * 0.99, Plaza.FOUNTAIN_HEIGHT),
		Vector2(r * 0.86, Plaza.FOUNTAIN_HEIGHT), Vector2(r * 0.84, Plaza.FOUNTAIN_HEIGHT * 0.55), Vector2(0.0, Plaza.FOUNTAIN_HEIGHT * 0.55),
	])
	var wall := MeshInstance3D.new()
	wall.mesh = Lathe.mesh(basin, 48, true)
	wall.material_override = stone
	root.add_child(wall)
	water_material.shader = WATER
	var water := MeshInstance3D.new()
	var disc := PlaneMesh.new()
	disc.size = Vector2(r * 1.7, r * 1.7)
	water.mesh = disc
	water.material_override = water_material
	water.position = Vector3(0.0, Plaza.FOUNTAIN_HEIGHT * 0.76, 0.0)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(water)
	var column := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.38, 0.0), Vector2(0.3, 0.5), Vector2(0.22, 1.0), Vector2(0.26, 1.5), Vector2(0.62, 1.75), Vector2(0.7, 1.9),
		Vector2(0.58, 1.95), Vector2(0.0, 1.95),
	])
	var pillar := MeshInstance3D.new()
	pillar.mesh = Lathe.mesh(column, 32, true)
	pillar.material_override = stone
	pillar.position = Vector3(0.0, Plaza.FOUNTAIN_HEIGHT * 0.5, 0.0)
	root.add_child(pillar)
	# The jet: a thin pale cone of water over the bowl.
	var jet := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.02
	cone.bottom_radius = 0.1
	cone.height = 0.9
	jet.mesh = cone
	var spray := StandardMaterial3D.new()
	spray.albedo_color = Color(0.85, 0.95, 1.0, 0.55)
	spray.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spray.emission_enabled = true
	spray.emission = Color(0.7, 0.9, 1.0)
	spray.emission_energy_multiplier = 0.4
	jet.material_override = spray
	jet.position = Vector3(0.0, Plaza.FOUNTAIN_HEIGHT * 0.5 + 2.4, 0.0)
	jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(jet)


# ---------- flowers, lamps and bunting ----------

func _planters() -> void:
	var spots: Array[Vector3] = [
		Vector3(-4.0, 0.0, 6.7), Vector3(-1.5, 0.0, 6.75), Vector3(2.0, 0.0, 6.75), Vector3(5.0, 0.0, 6.7), Vector3(-9.7, 0.0, 1.0),
		Vector3(9.7, 0.0, -0.2), Vector3(9.7, 0.0, 3.0), Vector3(-2.5, 0.0, -6.7), Vector3(1.4, 0.0, -6.7),
	]
	for at in spots:
		var root := Node3D.new()
		root.position = at
		add_child(root)
		var along_x := absf(at.x) < 9.0
		var len := 1.8
		var size := Vector3(len, 0.42, 0.5) if along_x else Vector3(0.5, 0.42, len)
		_box(root, Vector3(0.0, 0.21, 0.0), size, _wood(Color(0.46, 0.3, 0.18), 0.12))
		_box(root, Vector3(0.0, 0.4, 0.0), size * Vector3(0.94, 0.1, 0.8), _plain(Color(0.2, 0.14, 0.09), 1.0))
		for k in 9:
			var t := (k + 0.5) / 9.0 - 0.5
			var off := Vector3(t * len * 0.9, 0.56 + 0.06 * sin(k * 1.9), 0.06 * sin(k * 2.7))
			if not along_x:
				off = Vector3(off.z, off.y, off.x)
			_ball(root, off, 0.13, _plain(FLOWERS[(k + int(at.x)) % FLOWERS.size()], 0.5))
			_ball(root, off + Vector3(0.0, -0.12, 0.0), 0.16, _plain(Color(0.2, 0.5, 0.18), 0.7))


func _lamps() -> void:
	var spots: Array[Vector3] = [Vector3(-10.5, 0.0, -2.6), Vector3(10.5, 0.0, -2.6), Vector3(-10.5, 0.0, 3.0), Vector3(10.5, 0.0, 3.0), Vector3(-3.6, 0.0, -7.6), Vector3(3.2, 0.0, -7.6)]
	var iron := _plain(Color(0.12, 0.13, 0.15), 0.5, 0.5)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(1.0, 0.9, 0.6)
	glass.emission_enabled = true
	glass.emission = Color(1.0, 0.85, 0.5)
	glass.emission_energy_multiplier = 0.6
	for at in spots:
		var root := Node3D.new()
		root.position = at
		add_child(root)
		_box(root, Vector3(0.0, 1.9, 0.0), Vector3(0.09, 3.8, 0.09), iron)
		_box(root, Vector3(0.0, 0.2, 0.0), Vector3(0.3, 0.4, 0.3), iron)
		_box(root, Vector3(0.0, 3.95, 0.0), Vector3(0.3, 0.4, 0.3), glass, false)
		_box(root, Vector3(0.0, 4.22, 0.0), Vector3(0.4, 0.08, 0.4), iron)


## Flags strung along each stall's front edge and across the back of the square.
func _bunting() -> void:
	var colours: Array[Color] = [Color(0.95, 0.3, 0.3), Color(1.0, 0.85, 0.25), Color(0.3, 0.65, 0.95), Color(0.35, 0.8, 0.45), Color(0.95, 0.95, 0.95)]
	var strings: Array = []
	for s in Plaza.STALLS:
		strings.append([Vector3(s.x - s.z * 0.5, CANOPY_FRONT + 0.2, s.y + s.w * 0.5 + 0.25), Vector3(s.x + s.z * 0.5, CANOPY_FRONT + 0.2, s.y + s.w * 0.5 + 0.25)])
	strings.append([Vector3(-9.8, 3.4, -Plaza.HALF.y + 0.4), Vector3(9.8, 3.4, -Plaza.HALF.y + 0.4)])
	var holder := Node3D.new()
	add_child(holder)
	var flag := PrismMesh.new()
	flag.size = Vector3(0.24, 0.3, 0.01)
	for string in strings:
		var a: Vector3 = string[0]
		var b: Vector3 = string[1]
		var n := int(a.distance_to(b) / 0.4)
		for k in n:
			var t := (k + 0.5) / n
			var p := a.lerp(b, t)
			p.y -= 0.22 * sin(t * PI) + 0.15
			var m := MeshInstance3D.new()
			m.mesh = flag
			m.material_override = _plain(colours[(k + int(a.x)) % colours.size()], 0.8)
			m.position = p
			m.rotation.z = PI
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(m)
