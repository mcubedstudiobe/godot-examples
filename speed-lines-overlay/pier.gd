class_name Pier
extends Node3D
## A seaside pier at sunset, built as a ring of boardwalk sections that is handed forward as the skater races along it, so the pier never ends and every run sees
## the same stalls, bunting and lamp posts in the same places (what stands in each section is a hash of its number). Each section holds the planks, the rails and
## posts, a lamp post on each side with bunting strung to the next one, a stall or a pile of crates on each side, and a gull on a mooring post on each side.

const SECTION := 12.0
## How many sections are alive: a few ahead of the skater (behind the camera) and the rest behind it, where the camera looks.
const AHEAD := 2
const BEHIND := 9
const DECK_HALF := 3.5
const RAIL_X := 3.4
## Where the gulls' mooring posts stand, at the edge of the walkway.
const POST_X := 2.3
const WATER_Y := -1.9

var sections: Array[Section] = []
var materials := {}
var sea: MeshInstance3D
var first := -1000
var clock := 0.0


## One boardwalk section and what stands on it.
class Section:
	extends Node3D
	var index := -1
	var stalls: Array = [[], []]
	var gulls: Array[Gull] = []
	var posts: Array[Node3D] = []
	var crates: Array[Node3D] = []


func _mat(name: String, colour: Color, rough := 0.6, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	if materials.has(name):
		return materials[name]
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = colour
		m.emission_energy_multiplier = glow
	materials[name] = m
	return m


func _striped(a: Color, b: Color, stripes := 8.0) -> ShaderMaterial:
	var key := "stripes%s%s%s" % [a.to_html(), b.to_html(), stripes]
	if materials.has(key):
		return materials[key]
	var m := ShaderMaterial.new()
	m.shader = preload("res://stripes.gdshader")
	m.set_shader_parameter(&"colour_a", a)
	m.set_shader_parameter(&"colour_b", b)
	m.set_shader_parameter(&"stripes", stripes)
	materials[key] = m
	return m


func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = material
	mi.position = at
	parent.add_child(mi)
	return mi


func _cylinder(parent: Node3D, radius: float, height: float, at: Vector3, material: Material, top_radius := -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top_radius < 0.0 else top_radius
	mesh.height = height
	mesh.radial_segments = 16
	mi.mesh = mesh
	mi.material_override = material
	mi.position = at
	parent.add_child(mi)
	return mi


func _sphere(parent: Node3D, radius: float, at: Vector3, material: Material, squash := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 20
	mesh.rings = 10
	mi.mesh = mesh
	mi.material_override = material
	mi.position = at
	mi.scale = squash
	parent.add_child(mi)
	return mi


func build() -> void:
	var count := AHEAD + BEHIND + 1
	for i in count:
		var s := Section.new()
		_build_section(s)
		add_child(s)
		sections.append(s)
	_sea()


func _sea() -> void:
	sea = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(900.0, 900.0)
	sea.mesh = plane
	var m := ShaderMaterial.new()
	m.shader = preload("res://sea.gdshader")
	sea.material_override = m
	sea.position.y = WATER_Y
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)


func _build_section(s: Section) -> void:
	var wood_dark := _mat("wood_dark", Color("#4a3328"), 0.7)
	var wood := _mat("wood", Color("#8a5e3b"), 0.6)
	var white := _mat("white", Color("#f6efe2"), 0.55)
	# The deck: one box with the planks drawn on it from the world position, a darker skirt along each edge, and pilings down into the water.
	var deck_material := ShaderMaterial.new()
	deck_material.shader = preload("res://planks.gdshader")
	var deck := _box(s, Vector3(DECK_HALF * 2.0, 0.3, SECTION), Vector3(0.0, -0.15, -SECTION * 0.5), deck_material)
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	for side in [-1.0, 1.0]:
		_box(s, Vector3(0.16, 0.5, SECTION), Vector3(DECK_HALF * side, -0.2, -SECTION * 0.5), wood_dark)
		for k in 3:
			var z := -SECTION * (0.12 + 0.38 * k)
			_cylinder(s, 0.17, 3.6, Vector3((DECK_HALF - 0.1) * side, -1.8, z), wood_dark)
			_cylinder(s, 0.2, 0.25, Vector3((DECK_HALF - 0.1) * side, -1.62, z), _mat("band", Color("#2b2a3a"), 0.5, 0.5))
	for k in 4:
		_box(s, Vector3(DECK_HALF * 2.0, 0.22, 0.2), Vector3(0.0, -0.55, -SECTION * (0.12 + 0.25 * k)), wood_dark)
	for side_i in 2:
		var side: float = -1.0 if side_i == 0 else 1.0
		_rail(s, side, wood, white)
		_lamp(s, side, -SECTION * (0.25 if side_i == 0 else 0.75))
		_bunting(s, side, -SECTION * (0.25 if side_i == 0 else 0.75), side_i)
		s.stalls[side_i] = _stalls(s, side)
		var gull := Gull.new()
		gull.sound_index = side_i
		s.add_child(gull)
		s.gulls.append(gull)
		var post := Node3D.new()
		s.add_child(post)
		_cylinder(post, 0.1, Gull.POST_HEIGHT, Vector3(0.0, Gull.POST_HEIGHT * 0.5, 0.0), wood_dark, 0.075)
		_sphere(post, 0.085, Vector3(0.0, Gull.POST_HEIGHT, 0.0), wood_dark, Vector3(1.0, 0.7, 1.0))
		_cylinder(post, 0.105, 0.05, Vector3(0.0, Gull.POST_HEIGHT - 0.12, 0.0), white)
		s.posts.append(post)


## A rail along one edge: posts every metre and a half with two rails on top and a rope between them, and a bollard at each end.
func _rail(s: Section, side: float, wood: Material, white: Material) -> void:
	var posts := MultiMeshInstance3D.new()
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.12, 1.05, 0.12)
	multi.mesh = post_mesh
	multi.instance_count = 9
	for k in 9:
		multi.set_instance_transform(k, Transform3D(Basis.IDENTITY, Vector3(RAIL_X * side, 0.52, -SECTION * k / 8.0)))
	posts.multimesh = multi
	posts.material_override = wood
	s.add_child(posts)
	_box(s, Vector3(0.14, 0.07, SECTION), Vector3(RAIL_X * side, 1.07, -SECTION * 0.5), white)
	_box(s, Vector3(0.1, 0.05, SECTION), Vector3(RAIL_X * side, 0.62, -SECTION * 0.5), wood)


## A lamp post: a dark iron pole on a flared foot with a curved arm that holds a glowing glass lantern over the path.
func _lamp(s: Section, side: float, z: float) -> void:
	var iron := _mat("iron", Color("#26323a"), 0.45, 0.6)
	var glass := _mat("lantern", Color("#ffd9a0"), 0.2, 0.0, 1.3)
	var x := (RAIL_X - 0.2) * side
	_cylinder(s, 0.16, 0.3, Vector3(x, 0.15, z), iron, 0.1)
	_cylinder(s, 0.055, 3.4, Vector3(x, 1.9, z), iron)
	_sphere(s, 0.09, Vector3(x, 3.62, z), iron)
	_box(s, Vector3(0.7, 0.05, 0.05), Vector3(x - 0.35 * side, 3.55, z), iron).rotation.z = 0.0
	_cylinder(s, 0.13, 0.06, Vector3(x - 0.7 * side, 3.52, z), iron, 0.2)
	_sphere(s, 0.17, Vector3(x - 0.7 * side, 3.34, z), glass, Vector3(1.0, 1.2, 1.0))
	_cylinder(s, 0.03, 0.12, Vector3(x - 0.7 * side, 3.14, z), iron, 0.05)


## Bunting from this lamp post to the next one on the same side: a sagging cord with a flag every half metre, in a repeating row of colours.
func _bunting(s: Section, side: float, z: float, side_i: int) -> void:
	var colours := [Color("#ff6f61"), Color("#ffd23f"), Color("#2ec4b6"), Color("#f7f0e3"), Color("#7b61ff")]
	var flags := MultiMeshInstance3D.new()
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	var prism := PrismMesh.new()
	prism.size = Vector3(0.3, 0.38, 0.015)
	multi.mesh = prism
	var n := 22
	multi.instance_count = n
	var cord := MultiMeshInstance3D.new()
	var cord_multi := MultiMesh.new()
	cord_multi.transform_format = MultiMesh.TRANSFORM_3D
	var cord_mesh := BoxMesh.new()
	cord_mesh.size = Vector3(0.012, 0.012, 1.0)
	cord_multi.mesh = cord_mesh
	cord_multi.instance_count = n
	var x := (RAIL_X - 0.9) * side
	var top := 3.35
	var sag := 0.55
	var previous := Vector3(x, top, z)
	for k in n:
		var t := float(k + 1) / float(n)
		var here := Vector3(x, top - sag * 4.0 * t * (1.0 - t), z - SECTION * t)
		var mid := (here + previous) * 0.5
		var basis := Basis.looking_at(here - previous, Vector3.UP)
		basis = basis.scaled_local(Vector3(1.0, 1.0, previous.distance_to(here)))
		cord_multi.set_instance_transform(k, Transform3D(basis, mid))
		var flag_at := Vector3(x, top - sag * 4.0 * (t - 0.5 / n) * (1.0 - (t - 0.5 / n)), z - SECTION * (t - 0.5 / n))
		var tilt := Basis(Vector3.RIGHT, PI)
		multi.set_instance_transform(k, Transform3D(Basis(Vector3.UP, (PI / 2.0)) * tilt, flag_at - Vector3(0.0, 0.17, 0.0)))
		multi.set_instance_color(k, colours[(k + side_i * 2) % colours.size()])
		previous = here
	flags.multimesh = multi
	var flag_material := StandardMaterial3D.new()
	flag_material.vertex_color_use_as_albedo = true
	flag_material.roughness = 0.7
	flag_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	flags.material_override = flag_material
	s.add_child(flags)
	cord.multimesh = cord_multi
	cord.material_override = _mat("cord", Color("#3b2f2f"), 0.8)
	s.add_child(cord)


## Four kinds of thing along a side, one shown per section by its hash: an ice-cream stall, a fish-and-chip stall, a prize arcade, and a bench with crates and a rope coil.
func _stalls(s: Section, side: float) -> Array:
	var kinds: Array = []
	var x := (RAIL_X - 0.5) * side
	var z := -SECTION * 0.55
	var kind_ice := Node3D.new()
	kind_ice.position = Vector3(x, 0.0, z)
	_stall_body(kind_ice, side, Color("#ffb3c7"), Color("#fff3e6"), Color("#ff6f91"))
	var cone := _cylinder(kind_ice, 0.001, 0.5, Vector3(0.0, 2.95, 0.0), _mat("cone", Color("#e2a54a"), 0.6), 0.17)
	cone.rotation.x = PI
	_sphere(kind_ice, 0.2, Vector3(0.0, 3.3, 0.0), _mat("scoop1", Color("#ff9ebd"), 0.45))
	_sphere(kind_ice, 0.17, Vector3(0.0, 3.58, 0.0), _mat("scoop2", Color("#fff3e6"), 0.45))
	_sphere(kind_ice, 0.05, Vector3(0.0, 3.78, 0.0), _mat("cherry", Color("#e01e37"), 0.3))
	for k in 3:
		_sphere(kind_ice, 0.1, Vector3(-0.2 * side * (1 - k), 1.12, 0.45 - 0.45 * k), _mat("scoop%d" % k, [Color("#ffd1dc"), Color("#bde0fe"), Color("#c1f0c1")][k], 0.5)).position.x = 0.1 * -side
	s.add_child(kind_ice)
	kinds.append(kind_ice)
	var kind_fish := Node3D.new()
	kind_fish.position = Vector3(x, 0.0, z)
	_stall_body(kind_fish, side, Color("#2f6fb3"), Color("#f6efe2"), Color("#2f6fb3"))
	var fish := _sphere(kind_fish, 0.4, Vector3(0.0, 3.2, 0.0), _mat("fish", Color("#f4a259"), 0.35), Vector3(1.0, 0.8, 0.25))
	fish.rotation.y = PI / 2.0 * side
	var tail := MeshInstance3D.new()
	var tail_mesh := PrismMesh.new()
	tail_mesh.size = Vector3(0.4, 0.4, 0.07)
	tail.mesh = tail_mesh
	tail.material_override = _mat("fish", Color("#f4a259"), 0.35)
	tail.position = Vector3(0.0, 3.2, 0.5)
	tail.rotation = Vector3(0.0, 0.0, PI / 2.0)
	kind_fish.add_child(tail)
	_sphere(kind_fish, 0.05, Vector3(-0.04 * side, 3.28, -0.28), _mat("eye", Color("#1c1c28"), 0.2))
	for k in 2:
		_box(kind_fish, Vector3(0.5, 0.3, 0.4), Vector3(-0.2 * side, 1.2 + 0.0, -0.6 + 1.0 * k), _mat("crate", Color("#9c6b3f"), 0.8))
	s.add_child(kind_fish)
	kinds.append(kind_fish)
	var kind_arcade := Node3D.new()
	kind_arcade.position = Vector3(x, 0.0, z)
	_stall_body(kind_arcade, side, Color("#ffd23f"), Color("#e63946"), Color("#ffd23f"))
	var star := _sphere(kind_arcade, 0.42, Vector3(0.0, 3.3, 0.0), _mat("star", Color("#ffe066"), 0.3, 0.0, 1.4), Vector3(1.0, 1.0, 0.2))
	star.rotation.y = PI / 2.0 * side
	for k in 5:
		var a := TAU * k / 5.0
		var spike := _cylinder(kind_arcade, 0.001, 0.38, Vector3(0.0, 3.3 + 0.4 * cos(a), 0.4 * sin(a)), _mat("star", Color("#ffe066"), 0.3, 0.0, 1.4), 0.13)
		spike.rotation.x = -a - PI / 2.0 + PI
	for k in 6:
		_sphere(kind_arcade, 0.12, Vector3(-0.28 * side, 1.28, -0.7 + 0.28 * k), _mat("prize%d" % (k % 3), [Color("#ff6f61"), Color("#2ec4b6"), Color("#7b61ff")][k % 3], 0.5))
	s.add_child(kind_arcade)
	kinds.append(kind_arcade)
	var kind_none := Node3D.new()
	kind_none.position = Vector3(x, 0.0, z)
	var wood := _mat("wood", Color("#8a5e3b"), 0.6)
	_box(kind_none, Vector3(0.5, 0.06, 1.8), Vector3(0.1 * -side, 0.55, 0.0), wood)
	_box(kind_none, Vector3(0.5, 0.5, 0.06), Vector3(0.1 * -side, 0.85, -0.4 * side * 0.0 + 0.0), wood).position.x = side * 0.28
	for k in 2:
		_box(kind_none, Vector3(0.06, 0.55, 0.4), Vector3(0.1 * -side, 0.27, -0.7 + 1.4 * k), _mat("iron", Color("#26323a"), 0.45, 0.6))
	for k in 3:
		var barrel := _cylinder(kind_none, 0.3, 0.8, Vector3(0.1 * side, 0.4, -2.2 - 0.0 + 0.75 * k - 0.2), _mat("barrel", Color("#6c4a35"), 0.7))
		_cylinder(kind_none, 0.31, 0.06, Vector3(0.1 * side, 0.2, barrel.position.z), _mat("band", Color("#2b2a3a"), 0.5, 0.5))
		_cylinder(kind_none, 0.31, 0.06, Vector3(0.1 * side, 0.62, barrel.position.z), _mat("band", Color("#2b2a3a"), 0.5, 0.5))
	for k in 2:
		_box(kind_none, Vector3(0.6, 0.45, 0.5), Vector3(0.0, 0.225 + 0.45 * k, 1.9 - 0.15 * k), _mat("crate", Color("#9c6b3f"), 0.8)).rotation.y = 0.2 * k
	s.add_child(kind_none)
	kinds.append(kind_none)
	return kinds


## A stall's body: a white-and-colour counter on a trimmed base, two posts, a striped awning with a scalloped edge and a string of warm bulbs. The front faces the path.
func _stall_body(root: Node3D, side: float, main: Color, trim: Color, accent: Color) -> void:
	var wood := _mat("wood", Color("#8a5e3b"), 0.6)
	var cream := _mat("cream", trim, 0.6)
	var counter_material := _mat("counter" + main.to_html(), main, 0.5)
	var front := -side
	_box(root, Vector3(1.0, 1.0, 2.6), Vector3(0.0, 0.5, 0.0), counter_material)
	_box(root, Vector3(1.1, 0.07, 2.7), Vector3(0.0, 1.03, 0.0), cream)
	_box(root, Vector3(1.04, 0.14, 2.64), Vector3(0.0, 0.07, 0.0), _mat("wood_dark", Color("#4a3328"), 0.7))
	_box(root, Vector3(0.06, 1.6, 2.6), Vector3(0.52 * side, 1.9, 0.0), _mat("back" + accent.to_html(), accent.darkened(0.25), 0.7))
	for z in [-1.25, 1.25]:
		_box(root, Vector3(0.08, 1.9, 0.08), Vector3(0.1 * front, 1.95, z), wood)
	var awning := MeshInstance3D.new()
	var slab := BoxMesh.new()
	slab.size = Vector3(1.5, 0.05, 2.9)
	awning.mesh = slab
	awning.material_override = _striped(main, trim, 10.0)
	awning.position = Vector3(0.2 * front, 2.85, 0.0)
	awning.rotation.z = 0.28 * side
	root.add_child(awning)
	var valance := MeshInstance3D.new()
	var valance_mesh := BoxMesh.new()
	valance_mesh.size = Vector3(0.05, 0.22, 2.9)
	valance.mesh = valance_mesh
	valance.material_override = _striped(main, trim, 10.0)
	valance.position = Vector3(0.95 * front, 2.75 - 0.0, 0.0)
	root.add_child(valance)
	var bulbs := _mat("bulb", Color("#ffe3a8"), 0.2, 0.0, 3.0)
	for k in 7:
		_sphere(root, 0.045, Vector3(0.98 * front, 2.56 - 0.04 * sin(k * PI / 6.0), -1.2 + 0.4 * k), bulbs)
	_box(root, Vector3(0.3, 0.02, 1.8), Vector3(-0.1 * front, 1.15, 0.0), cream)


## Put section number `index` where it belongs and dress it by its hash.
func place(s: Section, index: int) -> void:
	s.index = index
	s.position = Vector3(0.0, 0.0, -SECTION * index)
	for side_i in 2:
		var kind := _kind(index, side_i)
		for k in s.stalls[side_i].size():
			(s.stalls[side_i][k] as Node3D).visible = (k == kind)
		var gull := s.gulls[side_i]
		var side := -1.0 if side_i == 0 else 1.0
		var along := 0.12 + 0.76 * _hash(index * 5 + side_i * 11 + 3)
		gull.perch(Vector3(POST_X * side, 0.0, -SECTION * along), side, index * 2 + side_i)
		s.posts[side_i].position = gull.home


func _hash(n: int) -> float:
	return fposmod(sin(float(n) * 127.1 + 311.7) * 43758.5453, 1.0)


## Which of the four things stands on this side of section `index`.
func _kind(index: int, side_i: int) -> int:
	# Sparse by design: the closest things to the lens are few, so the plain run does not whip past.
	var h := _hash(index * 7 + side_i * 13 + 1)
	return 3 if h > 0.5 else int(h * 6.0) % 3


## Keep the ring around the skater: sections from `AHEAD` ahead to `BEHIND` behind.
func follow(distance: float) -> void:
	var base := int(floor(distance / SECTION))
	if base == first:
		return
	first = base
	for index in range(base - BEHIND, base + AHEAD + 1):
		var s := sections[posmod(index, sections.size())]
		if s.index != index:
			place(s, index)


func update(skater_z: float, delta: float) -> void:
	clock += delta
	for s in sections:
		for gull in s.gulls:
			gull.update(skater_z, delta)
