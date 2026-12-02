class_name Course
extends Node3D
## The set: a crumbling cliff path at sunset, toy-like and never frightening. A flagstone path runs along a sunlit ledge, past the hazards (hazards.gd), to a
## round stone landing and the lantern shrine: a small stone shrine with the lantern in it, on a safe ledge. Past the edges of the ledge there is only warm haze and
## the sun on a distant sea, with a few rock stacks standing out of it: no drop is shown, and nothing falls. Everything is built from primitives and a few
## shaders, from one seed, so every run is the same cliff.
## This file is the place, not the lesson: the lesson is checkpoint.gd.

const SEED := 20261202
## The landing: its middle, its radius and how high its stone stands.
const LANDING_AT := Vector3.ZERO
const LANDING_RADIUS := 1.8
const LANDING_HEIGHT := 0.1
## The path runs from here to the landing, this wide (half-width).
const PATH_START_Z := -10.5
const PATH_HALF := 0.95
## The ledge: how far it reaches either side of the middle, where it begins and where it ends.
const LEDGE_HALF := 3.3
const LEDGE_FROM_Z := 3.0
const LEDGE_TO_Z := -19.0
## The lantern shrine: where its base stands, and where the lantern hangs in it.
const SHRINE_AT := Vector3(1.15, 0.0, -0.9)
## The lantern is drawn this much bigger than its natural size, so it reads on a phone.
const LANTERN_SCALE := 1.4
const LANTERN_AT := Vector3(1.15, 1.0, -0.9)
## The height of the shrine's shelf, the lantern's floor.
const SHELF_HEIGHT := 0.72
## Where a plush sits on the landing, and which way it faces (radians about Y).
const SEAT_AT := Vector3(0.0, 0.0, -0.55)
const SEAT_YAW := 0.1
## A few loose pebbles skitter at the edges of the path: how many, and how far each one jitters.
const PEBBLES := 9

var rng := RandomNumberGenerator.new()
## What the lesson drives: the lantern's glass, its flame and its halo.
var glass_material := StandardMaterial3D.new()
var flame_material := StandardMaterial3D.new()
var halo_material := StandardMaterial3D.new()
var halo := MeshInstance3D.new()
var rock_material: ShaderMaterial
var skitter: Array = []


func build() -> void:
	rng.seed = SEED
	rock_material = shader_material("res://rock.gdshader")
	_ledge()
	_path()
	_landing()
	_edge_rocks()
	_verge()
	_stacks()
	_shrine()
	_pebbles()


func shader_material(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	return m


func plain(colour: Color, rough := 0.7) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	return m


## Dressed stone for the shrine, a box of this half-size: courses of blocks, a dark base course, moss and worn edges.
func masonry(half_size: Vector3) -> ShaderMaterial:
	var m := shader_material("res://masonry.gdshader")
	m.set_shader_parameter(&"half_size", half_size)
	return m


## A rock material tinted a little differently each time it is asked for, so a heap of stones is not one grey.
func rock(tint := 0.0) -> ShaderMaterial:
	var m := shader_material("res://rock.gdshader")
	m.set_shader_parameter(&"base", Color(0.66, 0.55, 0.49).lerp(Color(0.78, 0.6, 0.48), tint))
	return m


func _ledge() -> void:
	# One slab of earth and turf; its sides show the rock face, which disappears into the haze below.
	var length := LEDGE_FROM_Z - LEDGE_TO_Z
	var box := BoxMesh.new()
	box.size = Vector3(LEDGE_HALF * 2.0, 1.6, length)
	var ledge := MeshInstance3D.new()
	ledge.mesh = box
	ledge.material_override = shader_material("res://turf.gdshader")
	ledge.position = Vector3(0.0, -0.8, (LEDGE_FROM_Z + LEDGE_TO_Z) * 0.5)
	add_child(ledge)


func _path() -> void:
	var length := LEDGE_FROM_Z - LEDGE_TO_Z - 0.4
	var strip := PlaneMesh.new()
	strip.size = Vector2(PATH_HALF * 2.0, length)
	var stones := MeshInstance3D.new()
	stones.mesh = strip
	var flag := shader_material("res://cobble.gdshader")
	flag.set_shader_parameter(&"stone_w", 0.5)
	flag.set_shader_parameter(&"stone_l", 0.44)
	stones.material_override = flag
	stones.position = Vector3(0.0, 0.012, (LEDGE_FROM_Z + LEDGE_TO_Z) * 0.5)
	add_child(stones)
	# A rough kerb of low stones down each side, each a little different.
	var z := LEDGE_TO_Z + 0.5
	while z < LEDGE_FROM_Z - 0.3:
		for side in [-1.0, 1.0]:
			var kerb := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radial_segments = 14
			sphere.rings = 7
			kerb.mesh = sphere
			var s := rng.randf_range(0.11, 0.19)
			kerb.scale = Vector3(s * 1.2, s * 0.8, s * 2.4)
			kerb.position = Vector3(side * (PATH_HALF + rng.randf_range(0.03, 0.12)), s * 0.35, z + rng.randf_range(-0.1, 0.1))
			kerb.rotation.y = rng.randf_range(-0.3, 0.3)
			kerb.material_override = rock(rng.randf())
			add_child(kerb)
		z += 0.42


func _landing() -> void:
	var stone := shader_material("res://cobble.gdshader")
	stone.set_shader_parameter(&"stone_w", 0.55)
	stone.set_shader_parameter(&"stone_l", 0.5)
	var step := MeshInstance3D.new()
	var lower := CylinderMesh.new()
	lower.top_radius = LANDING_RADIUS + 0.3
	lower.bottom_radius = LANDING_RADIUS + 0.36
	lower.height = LANDING_HEIGHT * 0.55
	lower.radial_segments = 64
	step.mesh = lower
	step.position.y = LANDING_HEIGHT * 0.275
	step.material_override = rock(0.3)
	add_child(step)
	var top := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = LANDING_RADIUS
	disc.bottom_radius = LANDING_RADIUS + 0.05
	disc.height = LANDING_HEIGHT
	disc.radial_segments = 64
	top.mesh = disc
	top.position.y = LANDING_HEIGHT * 0.5
	top.material_override = stone
	add_child(top)
	# Rim stones round the landing, some tilted: a ledge made by hand, a little worn.
	var count := 34
	for i in count:
		var a := TAU * float(i) / float(count) + rng.randf_range(-0.04, 0.04)
		var piece := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radial_segments = 12
		sphere.rings = 6
		piece.mesh = sphere
		var s := rng.randf_range(0.1, 0.16)
		piece.scale = Vector3(s * 2.2, s * 0.9, s * 1.5)
		piece.position = Vector3(cos(a) * (LANDING_RADIUS + 0.04), LANDING_HEIGHT + s * 0.25, sin(a) * (LANDING_RADIUS + 0.04))
		piece.rotation = Vector3(rng.randf_range(-0.12, 0.12), -a + PI * 0.5, rng.randf_range(-0.12, 0.12))
		piece.material_override = rock(rng.randf())
		add_child(piece)


## Rocks along both edges of the ledge: heaped, tilted, some broken off into slabs. They hide the edge, so the eye reads a rough lip and then haze.
func _edge_rocks() -> void:
	var z := LEDGE_FROM_Z
	while z > LEDGE_TO_Z:
		for side in [-1.0, 1.0]:
			var piece := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radial_segments = 14
			sphere.rings = 8
			piece.mesh = sphere
			var s := rng.randf_range(0.3, 0.7)
			piece.scale = Vector3(s * rng.randf_range(0.9, 1.4), s * rng.randf_range(0.6, 1.0), s * rng.randf_range(0.9, 1.6))
			piece.position = Vector3(side * (LEDGE_HALF - rng.randf_range(0.0, 0.35)), s * 0.3, z + rng.randf_range(-0.3, 0.3))
			piece.rotation = Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.0, TAU), rng.randf_range(-0.3, 0.3))
			piece.material_override = rock(rng.randf())
			add_child(piece)
		z -= rng.randf_range(0.6, 1.1)
	# Broken slabs lean at the lip here and there.
	for i in 12:
		var side := -1.0 if i % 2 == 0 else 1.0
		var slab := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(rng.randf_range(0.5, 0.9), 0.12, rng.randf_range(0.4, 0.7))
		slab.mesh = box
		slab.position = Vector3(side * (LEDGE_HALF - rng.randf_range(0.5, 1.0)), 0.1, rng.randf_range(LEDGE_TO_Z + 1.0, LEDGE_FROM_Z - 1.0))
		slab.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.0, TAU), rng.randf_range(-0.25, 0.25))
		slab.material_override = rock(rng.randf())
		add_child(slab)


## Tufts of dry grass, a few little wind-bent pines and wildflowers on the ledge either side of the path.
func _verge() -> void:
	var grass := plain(Color("#b8a548"), 0.95)
	var grass_dark := plain(Color("#7f8a3a"), 0.95)
	for i in 70:
		var side := -1.0 if i % 2 == 0 else 1.0
		var at := Vector3(side * rng.randf_range(PATH_HALF + 0.35, LEDGE_HALF - 0.5), 0.0, rng.randf_range(LEDGE_TO_Z + 0.5, LEDGE_FROM_Z - 0.3))
		if absf(at.x) < LANDING_RADIUS + 0.4 and absf(at.z) < LANDING_RADIUS + 0.4:
			continue
		for blade in 5:
			var cone := MeshInstance3D.new()
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.0
			mesh.bottom_radius = 0.035
			mesh.height = rng.randf_range(0.22, 0.42)
			mesh.radial_segments = 5
			cone.mesh = mesh
			cone.position = at + Vector3(rng.randf_range(-0.1, 0.1), mesh.height * 0.5, rng.randf_range(-0.1, 0.1))
			cone.rotation = Vector3(rng.randf_range(-0.3, 0.3), 0.0, rng.randf_range(-0.3, 0.3))
			cone.material_override = grass if blade % 2 == 0 else grass_dark
			add_child(cone)
	for i in 40:
		var side := -1.0 if i % 2 == 0 else 1.0
		var at := Vector3(side * rng.randf_range(PATH_HALF + 0.4, LEDGE_HALF - 0.6), 0.1, rng.randf_range(LEDGE_TO_Z + 0.5, LEDGE_FROM_Z - 0.3))
		if absf(at.x) < LANDING_RADIUS + 0.3 and absf(at.z) < LANDING_RADIUS + 0.3:
			continue
		var flower := MeshInstance3D.new()
		var bud := SphereMesh.new()
		bud.radius = 0.045
		bud.height = 0.09
		bud.radial_segments = 8
		bud.rings = 4
		flower.mesh = bud
		flower.position = at
		flower.material_override = plain([Color("#ff7a90"), Color("#ffd24d"), Color("#f4f0ff"), Color("#ff9d4a")][rng.randi() % 4], 0.9)
		add_child(flower)
	# Small bent pines: a lean trunk and two or three stacked, squashed cones.
	for spot in [Vector3(-2.7, 0.0, 1.5), Vector3(2.8, 0.0, -3.4), Vector3(-2.6, 0.0, -6.0), Vector3(2.7, 0.0, -9.5), Vector3(-2.8, 0.0, -12.0), Vector3(2.6, 0.0, -14.5)]:
		_pine(spot, rng.randf_range(0.8, 1.2))


func _pine(at: Vector3, size: float) -> void:
	var tree := Node3D.new()
	tree.position = at
	tree.rotation.z = rng.randf_range(-0.12, 0.12)
	add_child(tree)
	var trunk := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.05 * size
	cylinder.bottom_radius = 0.09 * size
	cylinder.height = 0.9 * size
	trunk.mesh = cylinder
	trunk.position.y = 0.45 * size
	trunk.material_override = shader_material("res://bark.gdshader")
	tree.add_child(trunk)
	var needles := plain(Color("#4f7a3c"), 0.9)
	for k in 3:
		var cone := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.0
		mesh.bottom_radius = (0.55 - 0.13 * k) * size
		mesh.height = 0.55 * size
		mesh.radial_segments = 16
		cone.mesh = mesh
		cone.position.y = (0.95 + 0.34 * k) * size
		cone.material_override = needles
		tree.add_child(cone)


## Rock stacks standing out of the haze far off, one behind another, fading with the fog.
func _stacks() -> void:
	for i in 16:
		var stack := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		var height := rng.randf_range(7.0, 22.0)
		mesh.top_radius = rng.randf_range(1.0, 2.6)
		mesh.bottom_radius = mesh.top_radius * rng.randf_range(1.5, 2.4)
		mesh.height = height
		mesh.radial_segments = 12
		stack.mesh = mesh
		var far := rng.randf_range(45.0, 130.0)
		stack.position = Vector3(rng.randf_range(-1.0, 1.0) * far * 0.8, height * 0.5 - 6.0, -far)
		stack.material_override = rock(rng.randf())
		add_child(stack)


func _pebbles() -> void:
	for i in PEBBLES:
		var side := -1.0 if i % 2 == 0 else 1.0
		var pebble := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radial_segments = 12
		sphere.rings = 6
		pebble.mesh = sphere
		var s := rng.randf_range(0.045, 0.085)
		pebble.scale = Vector3(s, s * 0.8, s * 1.1)
		var home := Vector3(side * rng.randf_range(PATH_HALF + 0.25, LEDGE_HALF - 0.6), s, rng.randf_range(LEDGE_TO_Z + 2.0, LEDGE_FROM_Z - 1.0))
		if absf(home.x) < LANDING_RADIUS + 0.3 and absf(home.z) < LANDING_RADIUS + 0.3:
			home.z -= 4.0
		pebble.position = home
		pebble.material_override = rock(rng.randf())
		add_child(pebble)
		skitter.append({"node": pebble, "home": home, "size": s, "phase": rng.randf_range(0.0, TAU), "rate": rng.randf_range(1.6, 3.2)})


## The loose pebbles jitter and hop along the edge, a plain function of the clock: they skitter, they never fall.
func set_time(seconds: float) -> void:
	for p in skitter:
		var node: MeshInstance3D = p["node"]
		var t: float = seconds * p["rate"] + p["phase"]
		var hop := maxf(sin(t), 0.0)
		node.position = p["home"] + Vector3(0.08 * sin(t * 0.5), 0.08 * hop * hop, 0.18 * sin(t * 0.25))
		node.rotation = Vector3(t * 0.7, t * 0.4, 0.0)


## The lantern shrine: a stone plinth with a shelf, two pillars, a back wall and a flat capstone, with the lantern on the shelf inside, a red ribbon
## tied to one pillar and a few offerings on the plinth. It stands on the landing's back edge, so the plush sits in front of it.
func _shrine() -> void:
	var shrine := Node3D.new()
	shrine.position = SHRINE_AT
	add_child(shrine)
	var plinth := MeshInstance3D.new()
	var plinth_box := BoxMesh.new()
	plinth_box.size = Vector3(1.4, SHELF_HEIGHT, 1.0)
	plinth.mesh = plinth_box
	plinth.position.y = SHELF_HEIGHT * 0.5
	plinth.material_override = masonry(Vector3(0.7, SHELF_HEIGHT * 0.5, 0.5))
	shrine.add_child(plinth)
	var step := MeshInstance3D.new()
	var step_box := BoxMesh.new()
	step_box.size = Vector3(1.5, 0.1, 1.2)
	step.mesh = step_box
	step.position.y = 0.05
	step.material_override = masonry(Vector3(0.75, 0.05, 0.6))
	shrine.add_child(step)
	var wall := MeshInstance3D.new()
	var wall_box := BoxMesh.new()
	wall_box.size = Vector3(1.4, 0.8, 0.2)
	wall.mesh = wall_box
	wall.position = Vector3(0.0, SHELF_HEIGHT + 0.4, -0.4)
	wall.material_override = masonry(Vector3(0.7, 0.4, 0.1))
	shrine.add_child(wall)
	for side in [-1.0, 1.0]:
		var pillar := MeshInstance3D.new()
		var pillar_box := BoxMesh.new()
		pillar_box.size = Vector3(0.24, 0.8, 0.8)
		pillar.mesh = pillar_box
		pillar.position = Vector3(side * 0.58, SHELF_HEIGHT + 0.4, -0.05)
		pillar.material_override = masonry(Vector3(0.12, 0.4, 0.4))
		shrine.add_child(pillar)
	var lintel := MeshInstance3D.new()
	var lintel_box := BoxMesh.new()
	lintel_box.size = Vector3(1.6, 0.12, 1.0)
	lintel.mesh = lintel_box
	lintel.position = Vector3(0.0, SHELF_HEIGHT + 0.86, -0.05)
	lintel.material_override = masonry(Vector3(0.8, 0.06, 0.5))
	shrine.add_child(lintel)
	var roof := MeshInstance3D.new()
	var cap := BoxMesh.new()
	cap.size = Vector3(1.7, 0.05, 1.1)
	roof.mesh = cap
	roof.position = Vector3(0.0, SHELF_HEIGHT + 0.945, -0.05)
	var tiles := shader_material("res://rock.gdshader")
	tiles.set_shader_parameter(&"base", Color(0.8, 0.44, 0.3))
	tiles.set_shader_parameter(&"dark", Color(0.46, 0.22, 0.2))
	tiles.set_shader_parameter(&"moss_amount", 0.12)
	roof.material_override = tiles
	shrine.add_child(roof)
	# A band of warm ochre trim under the capstone's edge.
	var trim := MeshInstance3D.new()
	var trim_box := BoxMesh.new()
	trim_box.size = Vector3(1.66, 0.04, 1.06)
	trim.mesh = trim_box
	trim.position = Vector3(0.0, SHELF_HEIGHT + 0.905, -0.05)
	trim.material_override = plain(Color("#d9a14e"), 0.6)
	shrine.add_child(trim)
	var ribbon := MeshInstance3D.new()
	var band := CylinderMesh.new()
	band.top_radius = 0.135
	band.bottom_radius = 0.135
	band.height = 0.08
	ribbon.mesh = band
	ribbon.position = Vector3(-0.58, SHELF_HEIGHT + 0.55, 0.0)
	ribbon.scale = Vector3(1.0, 1.0, 3.2)
	ribbon.material_override = plain(Color("#e0454a"), 0.7)
	shrine.add_child(ribbon)
	# Offerings on the step: three little stones stacked, and a pale flower.
	for k in 3:
		var cairn := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radial_segments = 12
		sphere.rings = 6
		cairn.mesh = sphere
		var s := 0.1 - 0.025 * k
		cairn.scale = Vector3(s, s * 0.7, s)
		cairn.position = Vector3(-0.55, 0.1 + s * 0.6 + 0.09 * k, 0.55)
		cairn.material_override = rock(float(k) * 0.3)
		shrine.add_child(cairn)
	_lantern()


func _lantern() -> void:
	var iron := plain(Color("#2c3a3a"), 0.4)
	iron.metallic = 0.6
	# The lantern: an iron cap and base, four corner bars, a glass box with a flame inside, and a ring to hang it by.
	var lantern := Node3D.new()
	lantern.position = LANTERN_AT
	lantern.scale = Vector3.ONE * LANTERN_SCALE
	add_child(lantern)
	glass_material.albedo_color = Color(0.95, 0.88, 0.72, 0.28)
	glass_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_material.roughness = 0.1
	glass_material.emission_enabled = true
	glass_material.emission = Color("#ffb04a")
	glass_material.emission_energy_multiplier = 0.0
	var glass := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.26, 0.34, 0.26)
	glass.mesh = box
	glass.material_override = glass_material
	lantern.add_child(glass)
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var bar := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.026, 0.36, 0.026)
		bar.mesh = b
		bar.position = Vector3(corner.x * 0.132, 0.0, corner.y * 0.132)
		bar.material_override = iron
		lantern.add_child(bar)
	var cap := MeshInstance3D.new()
	var roof := CylinderMesh.new()
	roof.top_radius = 0.02
	roof.bottom_radius = 0.22
	roof.height = 0.14
	roof.radial_segments = 4
	cap.mesh = roof
	cap.rotation_degrees.y = 45.0
	cap.position.y = 0.25
	cap.material_override = iron
	lantern.add_child(cap)
	var floor_plate := MeshInstance3D.new()
	var plate := BoxMesh.new()
	plate.size = Vector3(0.3, 0.04, 0.3)
	floor_plate.mesh = plate
	floor_plate.position.y = -0.19
	floor_plate.material_override = iron
	lantern.add_child(floor_plate)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.035
	torus.outer_radius = 0.06
	ring.mesh = torus
	ring.rotation_degrees.x = 90.0
	ring.position.y = 0.36
	ring.material_override = iron
	lantern.add_child(ring)
	flame_material.albedo_color = Color("#ffe3a0")
	flame_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var flame := MeshInstance3D.new()
	var bulb := SphereMesh.new()
	bulb.radius = 0.055
	bulb.height = 0.15
	flame.mesh = bulb
	flame.position.y = -0.04
	flame.material_override = flame_material
	flame.name = "Flame"
	lantern.add_child(flame)
	# The halo: a soft additive disc that always faces the camera, behind the glass.
	halo_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	halo_material.albedo_texture = _glow_texture()
	halo_material.albedo_color = Color(1.0, 0.62, 0.25, 0.0)
	halo_material.disable_fog = true
	halo_material.no_depth_test = false
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	halo.mesh = quad
	halo.material_override = halo_material
	halo.position = Vector3(0.0, 0.0, 0.0)
	halo.scale = Vector3.ONE * 1.6
	lantern.add_child(halo)


func _glow_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 128
	texture.height = 128
	return texture


