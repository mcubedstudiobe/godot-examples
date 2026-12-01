class_name Scenery
extends Node3D
## A sunny beach round the race track: the loop of packed sand and boardwalk sits on a flat beach that slopes down on the
## outside into a shallow turquoise sea. A rope on wooden posts fences both sides of the whole loop, and the outer verge is ringed
## by sandcastles, upturned buckets, spades, striped towels, beach umbrellas, deck chairs, crates, signs, lifebuoys,
## surfboards and beach balls. A pier runs out to
## sea, a range of far dunes stands across the water, gulls circle overhead, and the finish gate (a chequered strip, two tall
## posts with bunting and a chequered banner) crosses the boardwalk, with a painted line and two small flags where the finish
## zone starts.
##
## Everything is built from code with a seeded random generator, so the beach is the same every run. Nothing here is a physics
## body. The gulls, the sea, the clouds and the bunting keep moving while the game is held (this node never pauses).
##
## The track's frames are the map: `track.frame_at(progress, lateral)` has x to the LEFT of the way of travel, y up and z
## forward, and the loop runs clockwise seen from above, so the outside (positive lateral) is on the left and the infield on
## the right. The camera sits in the infield and looks outward, so the sun, the fill and the rim light turn with it (see
## `_follow_camera`): its key always comes from behind the camera's shoulder and lights the racers' faces.

const SEED := 20261201
const SKY_SHADER := preload("res://beach_sky.gdshader")
const SAND_SHADER := preload("res://sand.gdshader")
const SEA_SHADER := preload("res://sea.gdshader")
const CASTLE_SHADER := preload("res://castle.gdshader")
const DUNE_SHADER := preload("res://dune.gdshader")
const STRIPES_SHADER := preload("res://stripes.gdshader")
const CHECKER_SHADER := preload("res://checker.gdshader")
const TUFT_SHADER := preload("res://tuft.gdshader")
const PENNANT_SHADER := preload("res://pennant.gdshader")
const BOARDS_SHADER := preload("res://boards.gdshader")
const SAND_ART_SHADER := preload("res://sand_art.gdshader")
const WOOD_SHADER := preload("res://wood.gdshader")

## The sea's surface, and how far beyond the strip's edge the beach stays flat before it slopes into the water.
const SEA_LEVEL := -0.32
const FLAT_BEYOND := 12.0
## Below this height the sand is wet and nothing is put on it.
const DRY_LIMIT := -0.1
const SEA_FLOOR := -9.0
## The rope fence on both sides of the whole loop: how far beyond the strip's edge its posts stand, how far apart they are
## (about), how tall they are (the infield side stays low, so the follow camera sees over it) and how the rope hangs from them.
const BORDER_OFFSET := 0.9
const BORDER_SPACING := 5.5
const BORDER_POST_OUTSIDE := 0.95
const BORDER_POST_INFIELD := 0.7
const BORDER_ROPE_RADIUS := 0.042
const BORDER_ROPE_SAG := 0.14
const BORDER_SUBDIVISIONS := 8
## The finish gate: its posts' lateral offset and height, and the height the bunting is hung at on them.
const GATE_LATERAL := 7.2
const GATE_HEIGHT := 4.9
const BUNTING_HEIGHT := 4.6
const BUNTING_SAG := 0.55
const BUNTING_COUNT := 19
## The pier: where along the track it leaves the beach, its heading off the outward direction, length and deck height.
const PIER_AT := 8.0
const PIER_START := 15.5
const PIER_TURN := 38.0
const PIER_LENGTH := 64.0
const PIER_DECK := 0.95
## The verge props: how many metres of loop each cluster covers, and the nearest and furthest lateral offset a prop may take
## (the nearest is about three metres beyond the outer fence).
const CLUSTER_METRES := 11.0
const VERGE_NEAR := 9.6
const VERGE_FAR := 17.0
## The far dunes: how far beyond the loop's outline their ring begins and ends.
const DUNE_START := 150.0
const DUNE_END := 560.0
## How many gulls circle.
const GULLS := 11

enum Kind { CASTLE, UMBRELLA, DECKCHAIR, CRATES, SIGN, LIFEBUOY, BUCKET, SPADE, TOWEL, SURFBOARD, BALL }

var sun: DirectionalLight3D
var fill: DirectionalLight3D
var rim: DirectionalLight3D
var track: Track
var rng := RandomNumberGenerator.new()
var clock := 0.0
var light_rig := Node3D.new()
var rig_yaw := 0.0
var rig_ready := false
var flyers: Array[Flyer] = []
var dunes := FastNoiseLite.new()
## Footprints already taken on the verge, as (world x, world z, radius), so props never overlap.
var taken: Array[Vector3] = []
var shell_spots: Array[Transform3D] = []
var whelk_spots: Array[Transform3D] = []
var star_spots: Array[Transform3D] = []
var material_cache := {}
var peg_mesh: ArrayMesh
var flag_mesh: ArrayMesh
var perch_spots: Array[Vector3] = []


## One gull: the nodes that move and the circle it flies. `perched` gulls sit on a post and only turn their heads.
class Flyer extends RefCounted:
	var root: Node3D
	var wing_l: Node3D
	var wing_r: Node3D
	var tip_l: Node3D
	var tip_r: Node3D
	var head: Node3D
	var centre := Vector3.ZERO
	var radius := 10.0
	var height := 10.0
	var speed := 6.0
	var phase := 0.0
	var turn := 1.0
	var rate := 5.0
	var perched := false


func build(track_: Track) -> void:
	track = track_
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.seed = SEED
	dunes.seed = SEED
	dunes.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	dunes.frequency = 0.03
	peg_mesh = _lathe([[0.0, 0.0], [1.0, 0.0], [1.0, 0.7], [0.72, 1.0], [0.0, 1.12]], 8)
	flag_mesh = _flag(1.0, 0.7)
	_environment()
	_lights()
	_ground()
	_sea()
	_far_dunes()
	_pier()
	_tufts()
	_verge_props()
	_infield_props()
	_sand_art()
	_borders()
	_litter()
	_gate()
	_finish_zone()
	_gulls()


func _process(delta: float) -> void:
	clock += delta
	_follow_camera(delta)
	for flyer in flyers:
		_fly(flyer)


# ---------- the sky, the haze and the lights ----------

func _environment() -> void:
	var sky_material := ShaderMaterial.new()
	sky_material.shader = SKY_SHADER
	var sky := Sky.new()
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.55
	env.ambient_light_color = Color(1.0, 0.94, 0.84)
	env.ambient_light_energy = 0.62
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.62
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.3
	env.glow_strength = 0.9
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.3
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	# Only a thin sea haze, so the far beach, the pier and the dunes stay clear and the road is never tinted by it.
	env.fog_enabled = true
	env.fog_light_color = Color("#9fd0f2")
	env.fog_density = 0.0006
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.0
	env.ssao_enabled = true
	env.ssao_radius = 0.6
	env.ssao_intensity = 1.2
	env.ssao_light_affect = 0.15
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.2
	var holder := WorldEnvironment.new()
	holder.environment = env
	add_child(holder)


## Three directional lights on one rig that turns with the camera: a warm sun over the camera's left shoulder (the key, and
## the only light that casts shadows), a pale blue fill from the right so no shadow blacks out a face, and a golden rim from
## beyond the racers. Each light shines along the rig's -Z, so a rig facing the way the camera looks lights what it sees.
func _lights() -> void:
	add_child(light_rig)
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.93, 0.8)
	sun.light_energy = 1.75
	sun.light_specular = 1.0
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 40.0
	sun.light_angular_distance = 1.2
	sun.rotation_degrees = Vector3(-50.0, -32.0, 0.0)
	light_rig.add_child(sun)
	fill = DirectionalLight3D.new()
	fill.light_color = Color(0.82, 0.9, 1.0)
	fill.light_energy = 0.7
	fill.shadow_enabled = false
	fill.rotation_degrees = Vector3(-24.0, 62.0, 0.0)
	light_rig.add_child(fill)
	rim = DirectionalLight3D.new()
	rim.light_color = Color(1.0, 0.88, 0.62)
	rim.light_energy = 0.75
	rim.light_specular = 0.3
	rim.shadow_enabled = false
	rim.rotation_degrees = Vector3(-14.0, 168.0, 0.0)
	light_rig.add_child(rim)
	# Start facing the way the follow camera does at the line: outward, to the left of the way of travel.
	var out := track.frame_at(0.0, 0.0).basis.x
	rig_yaw = atan2(-out.x, -out.z)
	light_rig.rotation.y = rig_yaw


## Turn the light rig to the way the camera looks, smoothly (and at once after a big jump, such as a skip round the loop).
func _follow_camera(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var ahead := -cam.global_transform.basis.z
	ahead.y = 0.0
	if ahead.length() < 0.001:
		return
	var target := atan2(-ahead.x, -ahead.z)
	var gap := absf(angle_difference(rig_yaw, target))
	if not rig_ready or gap > 0.7:
		rig_yaw = target
		rig_ready = true
	else:
		rig_yaw = lerp_angle(rig_yaw, target, 1.0 - exp(-2.5 * delta))
	light_rig.rotation.y = rig_yaw


# ---------- helpers ----------

func _std(color: Color, roughness := 0.4, specular := 0.5) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [color.to_html(), roughness, specular]
	if material_cache.has(key):
		return material_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic_specular = specular
	material_cache[key] = m
	return m


func _wood(tint: Color, plank := 0.14, grain := 0.3) -> ShaderMaterial:
	var key := "wood|%s|%s|%s" % [tint.to_html(), plank, grain]
	if material_cache.has(key):
		return material_cache[key]
	var m := ShaderMaterial.new()
	m.shader = WOOD_SHADER
	m.set_shader_parameter(&"tint", tint)
	m.set_shader_parameter(&"plank", plank)
	m.set_shader_parameter(&"grain", grain)
	material_cache[key] = m
	return m


func _striped(a: Color, b: Color, count: float, axis: int, wrinkle := 0.0, seed_ := 0.0, edge := 0.04) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = STRIPES_SHADER
	m.set_shader_parameter(&"colour_a", a)
	m.set_shader_parameter(&"colour_b", b)
	m.set_shader_parameter(&"count", count)
	m.set_shader_parameter(&"axis", axis)
	m.set_shader_parameter(&"wrinkle", wrinkle)
	m.set_shader_parameter(&"seed", seed_)
	m.set_shader_parameter(&"edge", edge)
	return m


func _sand_material() -> ShaderMaterial:
	if material_cache.has("castle"):
		return material_cache["castle"]
	var m := ShaderMaterial.new()
	m.shader = CASTLE_SHADER
	material_cache["castle"] = m
	return m


func _flag_material(colour: Color) -> ShaderMaterial:
	var key := "flag|%s" % colour.to_html()
	if material_cache.has(key):
		return material_cache[key]
	var m := ShaderMaterial.new()
	m.shader = PENNANT_SHADER
	m.set_shader_parameter(&"base", colour)
	material_cache[key] = m
	return m


## A mesh spun from a profile of (radius, height) points, from the bottom of the axis up the outside to the top.
func _lathe(points: Array, segments := 24, smooth := true) -> ArrayMesh:
	var profile := PackedVector2Array()
	for p: Array in points:
		profile.append(Vector2(p[0], p[1]))
	return Lathe.mesh(profile, segments, smooth)


## Several meshes merged into one: each part is [mesh, transform].
func _merged(parts: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Array in parts:
		st.append_from(part[0], 0, part[1])
	return st.commit()


## A flag: a triangle fixed along its short edge at the origin, flying toward +x, hanging `height` down from the top.
func _flag(width: float, height: float) -> ArrayMesh:
	var verts := PackedVector3Array([Vector3(0.0, 0.0, 0.0), Vector3(width, -height * 0.5, 0.0), Vector3(0.0, -height, 0.0)])
	var normals := PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


func _part(parent: Node, mesh: Mesh, material: Material, at: Vector3 = Vector3.ZERO, turn := Vector3.ZERO, scaled := Vector3.ONE, shadows := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	m.position = at
	m.rotation_degrees = turn
	m.scale = scaled
	if not shadows:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _cylinder(top: float, bottom: float, height: float, segments := 16) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = segments
	c.rings = 1
	return c


func _sphere(radius: float, squash := 1.0, segments := 20) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0 * squash
	s.radial_segments = segments
	s.rings = maxi(segments / 2, 6)
	return s


## Where the beach is at a lateral offset from the track and a world position: flat out to FLAT_BEYOND past the strip, then
## down into the sea, with soft dune mounds on the back of the beach where the noise is high.
func _land_height(lateral: float, at: Vector3) -> float:
	if lateral < 0.0:
		return 0.0
	var s := lateral - Track.HALF_WIDTH
	var d := s - FLAT_BEYOND
	var h := 0.0
	if d > 0.0:
		h = maxf(-0.07 * d - 0.012 * d * d, SEA_FLOOR)
	var zone := smoothstep(7.5, 10.5, s) * (1.0 - smoothstep(13.0, 16.5, s))
	h += 0.8 * smoothstep(0.25, 0.7, dunes.get_noise_2d(at.x, at.z)) * zone
	return h


func _spot(progress: float, lateral: float) -> Transform3D:
	var f := track.frame_at(progress, lateral)
	f.origin.y = _land_height(lateral, f.origin)
	return f


## Whether a footprint of `radius` at `at` is clear of everything placed so far; if so it is recorded.
func _claim(at: Vector3, radius: float) -> bool:
	for t in taken:
		if Vector2(at.x - t.x, at.z - t.y).length() < radius + t.z:
			return false
	taken.append(Vector3(at.x, at.z, radius))
	return true


# ---------- the ground, the sea and the far dunes ----------

func _ground() -> void:
	var rows := int(ceil(track.lap / 1.5))
	var step := track.lap / float(rows)
	var laterals: Array[float] = [-5.0, 0.0, 5.0]
	for l in range(6, 31):
		laterals.append(float(l))
	for l in range(34, 62, 4):
		laterals.append(float(l))
	for l in [68, 76, 86, 98]:
		laterals.append(float(l))
	var cols := laterals.size()
	var pos := PackedVector3Array()
	pos.resize(rows * cols)
	for r in rows:
		for c in cols:
			var f := track.frame_at(float(r) * step, laterals[c])
			var o := f.origin
			o.y = _land_height(laterals[c], o)
			pos[r * cols + c] = o
	var normals := PackedVector3Array()
	normals.resize(rows * cols)
	for r in rows:
		for c in cols:
			var along := pos[((r + 1) % rows) * cols + c] - pos[((r - 1 + rows) % rows) * cols + c]
			var across := pos[r * cols + mini(c + 1, cols - 1)] - pos[r * cols + maxi(c - 1, 0)]
			normals[r * cols + c] = along.cross(across).normalized()
	var indices := PackedInt32Array()
	for r in rows:
		var r2 := (r + 1) % rows
		for c in cols - 1:
			var a := r * cols + c
			var b := r2 * cols + c
			var a2 := r * cols + c + 1
			var b2 := r2 * cols + c + 1
			indices.append_array([a, a2, b, b, a2, b2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var sand := ShaderMaterial.new()
	sand.shader = SAND_SHADER
	sand.set_shader_parameter(&"sea_level", SEA_LEVEL)
	var ring := MeshInstance3D.new()
	ring.mesh = mesh
	ring.material_override = sand
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	# The infield: one flat polygon that starts under the strip, where the ring above begins.
	var outline := PackedVector2Array()
	var inner := PackedVector3Array()
	for r in rows:
		var o := pos[r * cols]
		outline.append(Vector2(o.x, o.z))
		inner.append(Vector3(o.x, 0.0, o.z))
	var tris := Geometry2D.triangulate_polygon(outline)
	if tris.is_empty():
		return
	var flat := PackedInt32Array()
	for i in range(0, tris.size(), 3):
		var p0 := inner[tris[i]]
		var p1 := inner[tris[i + 1]]
		var p2 := inner[tris[i + 2]]
		if (p1 - p0).cross(p2 - p0).y > 0.0:
			flat.append_array([tris[i], tris[i + 2], tris[i + 1]])
		else:
			flat.append_array([tris[i], tris[i + 1], tris[i + 2]])
	var up := PackedVector3Array()
	up.resize(inner.size())
	up.fill(Vector3.UP)
	var field := []
	field.resize(Mesh.ARRAY_MAX)
	field[Mesh.ARRAY_VERTEX] = inner
	field[Mesh.ARRAY_NORMAL] = up
	field[Mesh.ARRAY_INDEX] = flat
	var field_mesh := ArrayMesh.new()
	field_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, field)
	var infield := MeshInstance3D.new()
	infield.mesh = field_mesh
	infield.material_override = sand
	infield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(infield)


func _sea() -> void:
	var water := MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(3200.0, 3200.0)
	water.mesh = sheet
	var mat := ShaderMaterial.new()
	mat.shader = SEA_SHADER
	water.material_override = mat
	water.position = Vector3(track.centre.x, SEA_LEVEL, track.centre.z)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)


## A range of dunes and headlands far across the water, as one smooth heightfield in a ring round the loop: broad headlands at a
## few bearings, each carrying rows of crescent-shaped ridges with a gentle windward face, a steeper lee face and soft crests.
## Between the headlands the ground stays under the sea. The ring starts well beyond the beach, so it never touches the loop.
func _far_dunes() -> void:
	var around := 360
	var steps := 72
	var span := DUNE_END - DUNE_START
	var noise := FastNoiseLite.new()
	noise.seed = SEED + 3
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 1.0
	# How far the loop reaches from its middle in each direction, from a handful of points along it.
	var outline: Array[Vector3] = []
	var at := 0.0
	while at < track.lap:
		outline.append(track.frame_at(at, 0.0).origin - track.centre)
		at += 8.0
	# The headlands: bearing in degrees, half-width in degrees, and height in metres.
	var headlands := [[28.0, 10.0, 16.0], [66.0, 15.0, 22.0], [110.0, 9.0, 13.0], [150.0, 14.0, 24.0], [196.0, 11.0, 15.0],
			[238.0, 16.0, 21.0], [284.0, 9.0, 14.0], [322.0, 13.0, 19.0]]
	var cols := steps + 1
	var pos := PackedVector3Array()
	pos.resize(around * cols)
	for r in around:
		var bearing := 360.0 * float(r) / float(around)
		var dir := Vector3(cos(deg_to_rad(bearing)), 0.0, sin(deg_to_rad(bearing)))
		var reach := 0.0
		for o in outline:
			reach = maxf(reach, o.dot(dir))
		var mass := 0.0
		for hl: Array in headlands:
			var gap := absf(angle_difference(deg_to_rad(bearing), deg_to_rad(float(hl[0])))) / deg_to_rad(float(hl[1]))
			mass += float(hl[2]) * exp(-gap * gap)
		var arc := deg_to_rad(bearing) * (reach + DUNE_START + span * 0.5)
		for c in cols:
			var d := span * float(c) / float(steps)
			# The land: absent between the headlands, rising out of the sea on the near side and falling away on the far side.
			var land := smoothstep(0.0, 1.0, mass / 6.0) * smoothstep(20.0, 90.0, d) * (1.0 - smoothstep(0.62 * span, span, d))
			var lumps := noise.get_noise_2d(arc * 0.004 + 50.0, d * 0.006) * 0.5 + 0.5
			# The ridges: a wavy sawtooth across the range, rounded into soft crests, steeper on the lee side.
			var phase := d * 0.024 + noise.get_noise_2d(arc * 0.006, d * 0.01) * 2.0 + 1.4 * sin(arc * 0.012)
			var t := fposmod(phase, 1.0)
			var ridge := t / 0.78 if t < 0.78 else (1.0 - t) / 0.22
			ridge = ridge * ridge * (3.0 - 2.0 * ridge)
			var ridges := 5.0 * ridge * clampf(mass / 12.0, 0.0, 1.0) * smoothstep(40.0, 110.0, d)
			var height := -5.0 + land * (5.0 + mass * (0.5 + 0.5 * lumps) + ridges)
			var reach_d := reach + DUNE_START + d
			pos[r * cols + c] = track.centre + dir * reach_d + Vector3.UP * height
	var normals := PackedVector3Array()
	normals.resize(around * cols)
	for r in around:
		for c in cols:
			var along := pos[((r + 1) % around) * cols + c] - pos[((r - 1 + around) % around) * cols + c]
			var across := pos[r * cols + mini(c + 1, cols - 1)] - pos[r * cols + maxi(c - 1, 0)]
			normals[r * cols + c] = along.cross(across).normalized()
	var indices := PackedInt32Array()
	for r in around:
		var r2 := (r + 1) % around
		for c in steps:
			var a := r * cols + c
			var b := r2 * cols + c
			indices.append_array([a, a + 1, b, b, a + 1, b + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := ShaderMaterial.new()
	mat.shader = DUNE_SHADER
	var range_node := MeshInstance3D.new()
	range_node.mesh = mesh
	range_node.material_override = mat
	range_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(range_node)


# ---------- grass tufts and shells ----------

func _tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var local := RandomNumberGenerator.new()
	local.seed = SEED + 7
	var blades := 9
	for b in blades:
		var angle := TAU * float(b) / float(blades) + local.randf_range(-0.3, 0.3)
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var side := Vector3(-out.z, 0.0, out.x)
		var base := out * local.randf_range(0.02, 0.07)
		var h := local.randf_range(0.6, 1.0)
		var lean := local.randf_range(0.18, 0.42)
		var width := 0.045
		var rows := 4
		var prev_l := Vector3.ZERO
		var prev_r := Vector3.ZERO
		var prev_t := 0.0
		for i in rows + 1:
			var t := float(i) / float(rows)
			var w := width * (1.0 - t * t)
			var centre := base + out * (lean * t * t * h) + Vector3.UP * (h * t)
			var l := centre - side * w
			var r := centre + side * w
			if i > 0:
				var normal := (Vector3.UP + out * 0.6).normalized()
				var quad := [[prev_l, prev_t], [prev_r, prev_t], [l, t], [r, t]]
				for idx in [0, 1, 2, 1, 3, 2]:
					var v: Array = quad[idx]
					st.set_color(Color(local.randf(), 0.0, 0.0, v[1]))
					st.set_normal(normal)
					st.add_vertex(v[0])
			prev_l = l
			prev_r = r
			prev_t = t
	return st.commit()


func _tufts() -> void:
	var mesh := _tuft_mesh()
	var mat := ShaderMaterial.new()
	mat.shader = TUFT_SHADER
	var spots: Array[Transform3D] = []
	# On the back of the beach, thickest on the dunes; a few low ones across the infield.
	var tries := 0
	while spots.size() < int(track.lap * 0.9) and tries < 4000:
		tries += 1
		var lateral := rng.randf_range(VERGE_NEAR, 26.0)
		var f := _spot(rng.randf_range(0.0, track.lap), lateral)
		var height := f.origin.y
		if height < DRY_LIMIT:
			continue
		var chance := 0.2 + clampf(height * 1.2, 0.0, 0.7)
		if rng.randf() > chance:
			continue
		var s := rng.randf_range(0.45, 1.0)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 1.2, s, s * 1.2))
		spots.append(Transform3D(basis, f.origin))
	for i in int(track.lap * 0.3):
		var f := track.frame_at(rng.randf_range(0.0, track.lap), -rng.randf_range(Track.HALF_WIDTH + 6.0, 34.0))
		var s := rng.randf_range(0.28, 0.46)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 1.2, s, s * 1.2))
		spots.append(Transform3D(basis, f.origin))
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = spots.size()
	for i in spots.size():
		multi.set_instance_transform(i, spots[i])
	var holder := MultiMeshInstance3D.new()
	holder.multimesh = multi
	holder.material_override = mat
	holder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(holder)


## Shells and starfish scattered where props were placed and across the sand; made last, from the spots collected on the way.
func _litter() -> void:
	for i in int(track.lap / 5.0):
		var lateral := rng.randf_range(VERGE_NEAR, 21.0)
		if rng.randf() < 0.2:
			lateral = -rng.randf_range(Track.HALF_WIDTH + 6.0, 30.0)
		var f := _spot(rng.randf_range(0.0, track.lap), lateral)
		if f.origin.y < SEA_LEVEL + 0.2:
			continue
		var turn := Basis(Vector3.UP, rng.randf() * TAU)
		if rng.randf() < 0.5:
			shell_spots.append(Transform3D(turn.scaled(Vector3.ONE * rng.randf_range(0.8, 1.3)), f.origin))
		else:
			whelk_spots.append(Transform3D((turn * Basis(Vector3.BACK, deg_to_rad(88.0))).scaled(Vector3.ONE * rng.randf_range(0.8, 1.3)), f.origin + Vector3(0.0, 0.08, 0.0)))
	for i in int(track.lap / 16.0):
		var f := _spot(rng.randf_range(0.0, track.lap), rng.randf_range(VERGE_NEAR, 19.0) * (1.0 if rng.randf() < 0.8 else -1.4))
		if f.origin.y < SEA_LEVEL + 0.3:
			continue
		star_spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.3)), f.origin))
	# Across the near infield, flat and low things only: shells, starfish and a few more towels.
	for i in int(track.lap / 4.0):
		var f := track.frame_at(rng.randf_range(0.0, track.lap), -rng.randf_range(Track.HALF_WIDTH + 6.0, 18.0))
		var turn := Basis(Vector3.UP, rng.randf() * TAU)
		var grow := Vector3.ONE * rng.randf_range(0.8, 1.3)
		if rng.randf() < 0.55:
			shell_spots.append(Transform3D(turn.scaled(grow), f.origin))
		else:
			whelk_spots.append(Transform3D((turn * Basis(Vector3.BACK, deg_to_rad(88.0))).scaled(grow), f.origin + Vector3(0.0, 0.1, 0.0)))
	for i in int(track.lap / 18.0):
		var f := track.frame_at(rng.randf_range(0.0, track.lap), -rng.randf_range(Track.HALF_WIDTH + 6.0, 18.0))
		star_spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.3)), f.origin))
	var shell_colours := [Color("#fff4e2"), Color("#ffd9c2"), Color("#f7c1c8"), Color("#fff0b8"), Color("#e8f1ff")]
	_scatter(_lathe([[0.0, 0.0], [0.16, 0.0], [0.14, 0.055], [0.08, 0.11], [0.0, 0.13]], 14), shell_spots, shell_colours)
	_scatter(_lathe([[0.0, 0.0], [0.11, 0.0], [0.145, 0.055], [0.1, 0.1], [0.125, 0.155], [0.075, 0.195], [0.09, 0.26], [0.035, 0.3], [0.0, 0.33]], 12), whelk_spots, shell_colours)
	_scatter(_starfish_mesh(), star_spots, [Color("#ff8a3d"), Color("#ff6b57"), Color("#ffb347"), Color("#f2559a")])


func _scatter(mesh: Mesh, spots: Array[Transform3D], colours: Array) -> void:
	if spots.is_empty():
		return
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = mesh
	multi.instance_count = spots.size()
	for i in spots.size():
		multi.set_instance_transform(i, spots[i])
		multi.set_instance_color(i, colours[rng.randi() % colours.size()])
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.35
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var holder := MultiMeshInstance3D.new()
	holder.multimesh = multi
	holder.material_override = mat
	holder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(holder)


## A starfish: a soft five-armed dome, flat on the sand, about 0.2 m across.
func _starfish_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around := 40
	var rings := 6
	var grid: Array = []
	for i in rings + 1:
		var rho := float(i) / float(rings)
		var row: Array = []
		for k in around + 1:
			var a := TAU * float(k) / float(around)
			var arm := pow(0.5 + 0.5 * cos(5.0 * a), 0.8) * 0.65 + 0.35
			var radius := 0.24 * arm * rho
			var y := 0.07 * pow(maxf(1.0 - rho * rho, 0.0), 0.6) * (0.55 + 0.45 * arm)
			row.append(Vector3(cos(a) * radius, y, sin(a) * radius))
		grid.append(row)
	for i in rings:
		for k in around:
			var p00: Vector3 = grid[i][k]
			var p01: Vector3 = grid[i][k + 1]
			var p10: Vector3 = grid[i + 1][k]
			var p11: Vector3 = grid[i + 1][k + 1]
			for tri in [[p00, p10, p11], [p00, p11, p01]]:
				for v: Vector3 in tri:
					st.add_vertex(v)
	st.generate_normals()
	return st.commit()


# ---------- the verge: sandcastles, buckets, spades, towels, umbrellas and the rest ----------

func _verge_props() -> void:
	var heroes := [Kind.CASTLE, Kind.UMBRELLA, Kind.CASTLE, Kind.DECKCHAIR, Kind.CRATES, Kind.SURFBOARD, Kind.CASTLE, Kind.SIGN, Kind.UMBRELLA, Kind.LIFEBUOY, Kind.SURFBOARD]
	var smalls := [Kind.BUCKET, Kind.SPADE, Kind.TOWEL, Kind.BALL, Kind.BUCKET, Kind.TOWEL, Kind.SPADE, Kind.BALL]
	var last := -1
	var variant := 0
	var clusters := int(round(track.lap / CLUSTER_METRES))
	for i in clusters:
		var progress := (float(i) + 0.5) * track.lap / float(clusters) + rng.randf_range(-3.0, 3.0)
		var lateral := rng.randf_range(VERGE_NEAR + 1.0, VERGE_FAR - 1.5)
		var kind: int = heroes[rng.randi() % heroes.size()]
		while kind == last:
			kind = heroes[rng.randi() % heroes.size()]
		last = kind
		variant += 1
		if _near_gate(progress, lateral):
			continue
		_spawn(kind, progress, lateral, variant)
		var friends := rng.randi_range(3, 5)
		for j in friends:
			var small: int = smalls[rng.randi() % smalls.size()]
			while small == last:
				small = smalls[rng.randi() % smalls.size()]
			last = small
			for attempt in 6:
				var p := progress + rng.randf_range(-4.2, 4.2)
				var l := clampf(lateral + rng.randf_range(-3.2, 3.2), VERGE_NEAR, VERGE_FAR + 2.0)
				if _near_gate(p, l):
					continue
				if _spawn(small, p, l, variant + j):
					break
	# More small things between the clusters, so the long straights are never bare.
	for i in int(track.lap / 10.0):
		var progress := rng.randf_range(0.0, track.lap)
		var lateral := rng.randf_range(VERGE_NEAR, VERGE_FAR + 1.0)
		var small: int = smalls[rng.randi() % smalls.size()]
		if small == last or _near_gate(progress, lateral):
			continue
		last = small
		_spawn(small, progress, lateral, i)


## Keep the gate's posts and the finish line's strip clear.
func _near_gate(progress: float, lateral: float) -> bool:
	var along := absf(wrapf(progress, -track.lap * 0.5, track.lap * 0.5))
	return along < 4.0 and lateral < 12.0


## How big each kind of prop is footprint-wise (its reach, in metres at scale 1) and how much it is enlarged: everything is
## chunky and a little oversized, so it still reads from the camera's distance on a phone.
const PROP_SIZES := {
	Kind.CASTLE: [1.8, 1.35, 1.7],
	Kind.UMBRELLA: [1.5, 1.2, 1.4],
	Kind.DECKCHAIR: [1.0, 1.5, 1.8],
	Kind.CRATES: [0.9, 1.4, 1.7],
	Kind.SIGN: [0.6, 1.4, 1.6],
	Kind.LIFEBUOY: [0.7, 1.5, 1.8],
	Kind.BUCKET: [0.4, 1.8, 2.4],
	Kind.SPADE: [0.4, 1.2, 1.5],
	Kind.TOWEL: [1.2, 1.5, 1.8],
	Kind.SURFBOARD: [0.5, 0.8, 1.0],
	Kind.BALL: [0.4, 1.0, 1.4],
}


## Add one prop at a spot on the verge, if the ground there is dry, flat enough and free. Returns whether it was placed.
func _spawn(kind: int, progress: float, lateral: float, variant: int) -> bool:
	var f := _spot(progress, lateral)
	var size: Array = PROP_SIZES[kind]
	var grow := rng.randf_range(float(size[1]), float(size[2]))
	if f.origin.y < DRY_LIMIT or f.origin.y > 0.4:
		return false
	if not _claim(f.origin, float(size[0]) * grow):
		return false
	var holder := Node3D.new()
	holder.position = f.origin
	holder.rotation.y = rng.randf() * TAU
	if kind == Kind.SIGN or kind == Kind.DECKCHAIR or kind == Kind.CASTLE:
		# These have a front: turn it toward the infield, where the camera is, give or take a little.
		var toward := -f.basis.x
		holder.rotation.y = atan2(toward.x, toward.z) + rng.randf_range(-0.5, 0.5)
	holder.scale = Vector3.ONE * grow
	add_child(holder)
	_dress(holder, kind, variant)
	# A shell or two beside it.
	if rng.randf() < 0.5:
		shell_spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), f.origin + Vector3(rng.randf_range(-1.2, 1.2), 0.0, rng.randf_range(-1.2, 1.2))))
	return true


func _dress(holder: Node3D, kind: int, variant: int) -> void:
	match kind:
		Kind.CASTLE:
			_castle(holder, variant, rng.randf_range(0.85, 1.1))
		Kind.UMBRELLA:
			_umbrella(holder, variant)
		Kind.DECKCHAIR:
			_deck_chair(holder, variant)
		Kind.CRATES:
			_crates(holder, variant)
		Kind.SIGN:
			_sign(holder, variant)
		Kind.LIFEBUOY:
			_lifebuoy(holder)
		Kind.BUCKET:
			_bucket(holder, variant)
		Kind.SPADE:
			_spade(holder, variant)
		Kind.TOWEL:
			_towel(holder, variant)
		Kind.SURFBOARD:
			_surfboard(holder, variant)
		Kind.BALL:
			_beach_ball(holder, variant)


## Marks drawn in the sand of the infield, flat on the ground so nothing rises into the camera's view: a spiral, a hopscotch
## grid and a sun here and there, and two trails of footprints wandering along the loop.
func _sand_art() -> void:
	var quad := PlaneMesh.new()
	quad.size = Vector2(5.0, 5.0)
	var shapes := [0, 1, 2]
	var marks := int(track.lap / 18.0)
	for i in marks:
		var progress := (float(i) + 0.5) * track.lap / float(marks) + rng.randf_range(-5.0, 5.0)
		var lateral := -rng.randf_range(12.0, 16.0)
		var f := track.frame_at(progress, lateral)
		var mat := ShaderMaterial.new()
		mat.shader = SAND_ART_SHADER
		mat.set_shader_parameter(&"shape", shapes[i % shapes.size()])
		var art := _part(self, quad, mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
		art.transform = Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.9, 1.25)), f.origin + Vector3(0.0, 0.014, 0.0))
	var print_mesh := PlaneMesh.new()
	print_mesh.size = Vector2(0.34, 0.5)
	var print_mat := ShaderMaterial.new()
	print_mat.shader = SAND_ART_SHADER
	print_mat.set_shader_parameter(&"shape", 3)
	print_mat.set_shader_parameter(&"strength", 0.5)
	var prints: Array[Transform3D] = []
	for trail in 3:
		var start := rng.randf_range(0.0, track.lap)
		var lateral := -rng.randf_range(10.0, 15.0)
		var wander := rng.randf_range(0.0, TAU)
		for k in 46:
			var progress := start + float(k) * 0.62
			var offset := lateral + sin(progress * 0.19 + wander) * 1.6
			var f := track.frame_at(progress, offset + (0.14 if k % 2 == 0 else -0.14))
			var ahead := track.frame_at(progress + 0.62, lateral + sin((progress + 0.62) * 0.19 + wander) * 1.6)
			var heading := atan2(-(ahead.origin.x - f.origin.x), -(ahead.origin.z - f.origin.z))
			# The plane's -Z (toes) points the way of travel.
			var mirror := 1.0 if k % 2 == 0 else -1.0
			prints.append(Transform3D(Basis(Vector3.UP, heading + PI).scaled(Vector3(mirror, 1.0, 1.0)), f.origin + Vector3(0.0, 0.016, 0.0)))
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = print_mesh
	multi.instance_count = prints.size()
	for i in prints.size():
		multi.set_instance_transform(i, prints[i])
	var holder := MultiMeshInstance3D.new()
	holder.multimesh = multi
	holder.material_override = print_mat
	holder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(holder)


## Low things only: towels, buckets and a few small castles across the infield, none above 0.8 m and none nearer than about
## 8 m to the fence.
func _infield_props() -> void:
	var kinds := [Kind.TOWEL, Kind.BUCKET, Kind.CASTLE, Kind.TOWEL, Kind.BUCKET, Kind.TOWEL, Kind.CASTLE, Kind.BUCKET, Kind.TOWEL, Kind.BUCKET]
	var total := int(track.lap / 32.0)
	for i in total:
		var progress := (float(i) + 0.3) * track.lap / float(total) + rng.randf_range(-6.0, 6.0)
		var kind: int = kinds[i % kinds.size()]
		var lateral := -rng.randf_range(15.0, 26.0) if kind == Kind.CASTLE else -rng.randf_range(14.0, 26.0)
		var f := track.frame_at(progress, lateral)
		if not _claim(f.origin, 1.2):
			continue
		var holder := Node3D.new()
		holder.position = f.origin
		holder.rotation.y = rng.randf() * TAU
		holder.scale = Vector3.ONE * (0.4 if kind == Kind.CASTLE else 1.3)
		add_child(holder)
		# Castles here are the low styles only (a keep with turrets, a fort), so none rises above about 0.8 m.
		_dress(holder, kind, i * 3 + (2 if i % 2 == 0 else 0))


# ---------- the props ----------

const PRIMARIES := ["#e63946", "#2f6fe0", "#ffc61a", "#1fb5a8", "#ff7a2f", "#ff5c9a"]
const AWNINGS := [["#ff5a4f", "#fffaf0"], ["#1ec2c4", "#fffaf0"], ["#ff9a2f", "#fffaf0"], ["#ff6fae", "#fffaf0"], ["#2f6fe0", "#fffaf0"]]


func _castle(parent: Node3D, variant: int, scale_by: float) -> void:
	var style := variant % 3
	var parts: Array = []
	var ring_inner := 1.15
	var ring_outer := 1.6
	match style:
		0:
			# A keep with four round corner turrets inside a low curtain wall, all crenellated.
			_tower(parts, Vector3.ZERO, 0.52, 0.36, 0.95, 8)
			for corner in 4:
				var a := TAU * (float(corner) + 0.5) / 4.0
				_tower(parts, Vector3(cos(a), 0.0, sin(a)) * 1.02, 0.23, 0.16, 0.56, 5)
			parts.append([_lathe([[0.9, 0.0], [1.14, 0.0], [1.14, 0.3], [0.9, 0.3], [0.9, 0.0]], 28), Transform3D.IDENTITY])
			for i in 18:
				var a := TAU * (float(i) + 0.5) / 18.0
				parts.append([peg_mesh, Transform3D(Basis.from_scale(Vector3(0.05, 0.065, 0.05)), Vector3(cos(a), 0.3, sin(a)) * 1.02)])
		1:
			# A tall tower in three tiers with a pointed roof.
			ring_inner = 1.0
			ring_outer = 1.45
			_tower(parts, Vector3.ZERO, 0.66, 0.54, 0.55, 9)
			_tower(parts, Vector3(0.0, 0.55, 0.0), 0.45, 0.34, 0.5, 7)
			_tower(parts, Vector3(0.0, 1.05, 0.0), 0.28, 0.2, 0.42, 5)
			parts.append([_lathe([[0.0, 0.0], [0.28, 0.0], [0.0, 0.5]], 14), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.55, 0.0))])
		_:
			# A wide fort: three towers in a row joined by thick round walls.
			ring_inner = 0.0
			ring_outer = 0.0
			_tower(parts, Vector3(-1.0, 0.0, 0.0), 0.34, 0.25, 0.7, 6)
			_tower(parts, Vector3.ZERO, 0.46, 0.34, 0.95, 8)
			_tower(parts, Vector3(1.0, 0.0, 0.0), 0.34, 0.25, 0.7, 6)
			var wall := _lathe([[0.0, -0.5], [0.07, -0.49], [0.12, -0.45], [0.15, -0.38], [0.15, 0.38], [0.12, 0.45], [0.07, 0.49], [0.0, 0.5]], 14)
			for side in [-0.5, 0.5]:
				parts.append([wall, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(side, 0.2, 0.0))])
			parts.append([_lathe([[0.0, 0.0], [0.6, 0.0], [0.5, 0.24], [0.0, 0.3]], 18), Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 1.0, 0.7)), Vector3(0.0, 0.0, 0.55))])
	var holder := Node3D.new()
	holder.scale = Vector3.ONE * scale_by
	parent.add_child(holder)
	_part(holder, _merged(parts), _sand_material())
	if ring_outer > 0.0:
		var moat := _lathe([[ring_outer, 0.0], [ring_inner, 0.0]], 36)
		_part(holder, moat, _std(Color("#8a6e4a"), 0.6, 0.3), Vector3(0.0, 0.008, 0.0), Vector3.ZERO, Vector3.ONE, false)
	# The door, a dark arch in the keep's foot, and a flag or two.
	var door := _part(holder, _box(Vector3(0.2, 0.3, 0.05)), _std(Color("#6b4f32"), 0.7), Vector3(0.0, 0.15, 0.0), Vector3.ZERO)
	var flag_colours := [Color("#ff4f5e"), Color("#ffd23a"), Color("#3da1ff"), Color("#ff8a3d")]
	var top := 1.1
	if style == 1:
		top = 2.0
		door.position = Vector3(0.0, 0.15, 0.62)
	elif style == 0:
		top = 1.1
		door.position = Vector3(0.0, 0.15, 0.4)
	else:
		top = 1.1
		door.position = Vector3(0.0, 0.15, 0.4)
	_part(holder, _cylinder(0.009, 0.009, 0.5, 6), _std(Color("#f4ecdc"), 0.5), Vector3(0.0, top + 0.25, 0.0))
	var flag := _part(holder, flag_mesh, _flag_material(flag_colours[variant % flag_colours.size()]), Vector3(0.0, top + 0.49, 0.0), Vector3.ZERO, Vector3(0.3, 0.3, 0.3), false)
	flag.rotation_degrees.y = float(variant * 37 % 90)


## One round tower: a tapered, softly rounded shaft with a lip at the top and a ring of rounded merlons.
func _tower(parts: Array, at: Vector3, rb: float, rt: float, h: float, merlons: int) -> void:
	var body := _lathe([[0.0, 0.0], [rb, 0.0], [rt, h], [rt * 1.14, h + 0.006], [rt * 1.14, h + 0.07], [0.0, h + 0.07]], 22)
	parts.append([body, Transform3D(Basis.IDENTITY, at)])
	for i in merlons:
		var a := TAU * (float(i) + 0.5) / float(merlons)
		var xf := Transform3D(Basis.from_scale(Vector3(rt * 0.2, rt * 0.3, rt * 0.2)), at + Vector3(cos(a), 0.0, sin(a)) * rt * 0.98 + Vector3(0.0, h + 0.06, 0.0))
		parts.append([peg_mesh, xf])


func _bucket(parent: Node3D, variant: int) -> void:
	var colour := Color(PRIMARIES[variant % PRIMARIES.size()])
	var plastic := _std(colour, 0.28, 0.7)
	var body := _lathe([[0.0, 0.0], [0.2, 0.0], [0.168, 0.28], [0.16, 0.3], [0.13, 0.318], [0.0, 0.325]], 24)
	var turn := rng.randf_range(0.0, 360.0)
	var tilt := Vector3(rng.randf_range(-3.0, 3.0), turn, rng.randf_range(-3.0, 3.0))
	_part(parent, body, plastic, Vector3(0.0, 0.0, 0.0), tilt)
	var lip := _lathe([[0.2, 0.0], [0.222, 0.0], [0.222, 0.04], [0.2, 0.04], [0.2, 0.0]], 24)
	_part(parent, lip, _std(Color("#fffaf0"), 0.3, 0.7), Vector3.ZERO, tilt)
	var handle := TorusMesh.new()
	handle.inner_radius = 0.11
	handle.outer_radius = 0.14
	handle.rings = 18
	handle.ring_segments = 8
	_part(parent, handle, _std(Color("#fffaf0"), 0.35, 0.6), Vector3(0.34, 0.016, 0.1), Vector3(0.0, rng.randf_range(0.0, 90.0), 0.0), Vector3(1.0, 0.8, 1.0))


func _spade(parent: Node3D, variant: int) -> void:
	var colour := Color(PRIMARIES[(variant + 2) % PRIMARIES.size()])
	var plastic := _std(colour, 0.3, 0.7)
	var tilt := Vector3(rng.randf_range(10.0, 22.0), 0.0, rng.randf_range(-12.0, 12.0))
	var spade := Node3D.new()
	spade.rotation_degrees = tilt
	spade.position = Vector3(0.0, -0.03, 0.0)
	parent.add_child(spade)
	_part(spade, _cylinder(0.028, 0.028, 0.42, 10), plastic, Vector3(0.0, 0.3, 0.0))
	var blade := _part(spade, _sphere(1.0, 1.0, 16), plastic, Vector3(0.0, 0.1, 0.0))
	blade.scale = Vector3(0.13, 0.19, 0.02)
	var grip := TorusMesh.new()
	grip.inner_radius = 0.035
	grip.outer_radius = 0.065
	grip.rings = 14
	grip.ring_segments = 8
	_part(spade, grip, plastic, Vector3(0.0, 0.52, 0.0), Vector3(90.0, 0.0, 0.0))


func _towel(parent: Node3D, variant: int) -> void:
	var pair: Array = AWNINGS[variant % AWNINGS.size()]
	var plane := PlaneMesh.new()
	plane.size = Vector2(0.85, 1.7)
	plane.subdivide_width = 8
	plane.subdivide_depth = 16
	var mat := _striped(Color(pair[0]), Color(pair[1]), 7.0, 1, 0.012, float(variant) * 1.7)
	var tilt := Vector3(rng.randf_range(-2.0, 2.0), 0.0, rng.randf_range(-2.0, 2.0))
	_part(parent, plane, mat, Vector3(0.0, 0.04, 0.0), tilt, Vector3.ONE, false)


## A surfboard stuck upright in the sand, leaning a little: a long rounded blade in two bands of colour with a fin.
func _surfboard(parent: Node3D, variant: int) -> void:
	var pair: Array = AWNINGS[(variant + 2) % AWNINGS.size()]
	var lean := Vector3(rng.randf_range(-8.0, 8.0), 0.0, rng.randf_range(-10.0, 10.0))
	var tilted := Node3D.new()
	tilted.rotation_degrees = lean
	parent.add_child(tilted)
	var blade := _part(tilted, _sphere(1.0, 1.0, 20), _striped(Color(pair[0]), Color(pair[1]), 1.0, 1, 0.0, 0.0, 0.02), Vector3(0.0, 0.85, 0.0))
	blade.scale = Vector3(0.24, 1.0, 0.045)
	_part(tilted, _box(Vector3(0.03, 0.16, 0.18)), _std(Color(pair[0]), 0.4), Vector3(0.0, 0.2, -0.1))


## A beach ball resting on the sand: six bright panels round a white cap.
func _beach_ball(parent: Node3D, variant: int) -> void:
	var colour := Color(PRIMARIES[variant % PRIMARIES.size()])
	var ball := _part(parent, _sphere(0.3, 1.0, 20), _striped(colour, Color("#fffaf0"), 3.0, 0, 0.0, 0.0, 0.03), Vector3(0.0, 0.29, 0.0), Vector3(rng.randf_range(-30.0, 30.0), 0.0, rng.randf_range(-30.0, 30.0)))
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _umbrella(parent: Node3D, variant: int) -> void:
	var pair: Array = AWNINGS[variant % AWNINGS.size()]
	var lean := Vector3(rng.randf_range(-7.0, 7.0), 0.0, rng.randf_range(-9.0, 9.0))
	var tilted := Node3D.new()
	tilted.rotation_degrees = lean
	parent.add_child(tilted)
	_part(tilted, _cylinder(0.022, 0.026, 2.3, 10), _std(Color("#f4ecdc"), 0.4, 0.6), Vector3(0.0, 1.0, 0.0))
	var canopy := _lathe([[0.0, 2.0], [1.05, 1.74], [1.12, 1.72], [1.02, 1.78], [0.7, 2.1], [0.0, 2.24]], 32)
	_part(tilted, canopy, _striped(Color(pair[0]), Color(pair[1]), 8.0, 0, 0.0, 0.0, 0.03), Vector3(0.0, 0.0, 0.0))
	_part(tilted, _sphere(0.055, 1.0, 12), _std(Color("#f4ecdc"), 0.4, 0.6), Vector3(0.0, 2.26, 0.0))
	_part(tilted, _sphere(0.1, 0.6, 12), _std(Color(pair[0]), 0.5), Vector3(0.0, 1.62, 0.0))


func _deck_chair(parent: Node3D, variant: int) -> void:
	var pair: Array = AWNINGS[(variant + 1) % AWNINGS.size()]
	var frame := _wood(Color("#c98f4f"), 0.2, 0.25)
	var canvas := _striped(Color(pair[0]), Color(pair[1]), 6.0, 1, 0.0, 0.0, 0.05)
	var long := 0.55
	for side in [-0.27, 0.27]:
		# A side frame: a rear leg, a front leg and a sloping back rail.
		_part(parent, _box(Vector3(0.045, 0.62, 0.045)), frame, Vector3(side, 0.28, -0.3), Vector3(-18.0, 0.0, 0.0))
		_part(parent, _box(Vector3(0.045, 0.4, 0.045)), frame, Vector3(side, 0.19, 0.28), Vector3(20.0, 0.0, 0.0))
		_part(parent, _box(Vector3(0.045, 0.92, 0.045)), frame, Vector3(side, 0.58, -0.38), Vector3(-62.0, 0.0, 0.0))
		_part(parent, _box(Vector3(0.04, 0.04, 0.58)), frame, Vector3(side, 0.34, 0.0))
	_part(parent, _box(Vector3(0.58, 0.02, long)), canvas, Vector3(0.0, 0.34, 0.02), Vector3(8.0, 0.0, 0.0))
	_part(parent, _box(Vector3(0.58, 0.02, 0.78)), canvas, Vector3(0.0, 0.62, -0.5), Vector3(-62.0, 0.0, 0.0))


func _crates(parent: Node3D, variant: int) -> void:
	var paints := ["#d1493a", "#2aa8a0", "#e8a02a", "#4a7fd0"]
	var box := _box(Vector3(0.56, 0.5, 0.56))
	var layout := [Vector3(-0.3, 0.25, 0.0), Vector3(0.3, 0.25, 0.04), Vector3(0.0, 0.25, 0.62), Vector3(0.0, 0.75, 0.2)]
	for i in layout.size():
		var mat := _wood(Color(paints[(variant + i) % paints.size()]), 0.18, 0.22)
		_part(parent, box, mat, layout[i], Vector3(0.0, rng.randf_range(-12.0, 12.0), 0.0))


func _sign(parent: Node3D, variant: int) -> void:
	_part(parent, _lathe([[0.0, -0.1], [0.05, -0.1], [0.05, 1.3], [0.04, 1.36], [0.0, 1.38]], 10), _wood(Color("#9a6a3c"), 0.2, 0.35))
	var board := Node3D.new()
	board.position = Vector3(0.0, 1.12, 0.07)
	board.rotation_degrees = Vector3(0.0, rng.randf_range(-12.0, 12.0), 0.0)
	parent.add_child(board)
	var colours := ["#27b8c4", "#ff8a4d", "#4aa3f0"]
	_part(board, _box(Vector3(0.95, 0.52, 0.05)), _wood(Color(colours[variant % colours.size()]), 0.5, 0.15))
	_part(board, _cylinder(0.14, 0.14, 0.02, 24), _std(Color("#ffd23a"), 0.4), Vector3(-0.25, 0.04, 0.04), Vector3(90.0, 0.0, 0.0))
	for i in 3:
		_part(board, _box(Vector3(0.5, 0.045, 0.02)), _std(Color("#fffaf0"), 0.4), Vector3(0.18, -0.13 + float(i) * 0.1, 0.04))


func _lifebuoy(parent: Node3D) -> void:
	_part(parent, _lathe([[0.0, -0.1], [0.045, -0.1], [0.045, 1.0], [0.0, 1.04]], 10), _wood(Color("#b07d4a"), 0.2, 0.35))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.13
	ring.outer_radius = 0.36
	ring.rings = 28
	ring.ring_segments = 14
	_part(parent, ring, _striped(Color("#ff4b3e"), Color("#fffaf0"), 4.0, 0, 0.0, 0.0, 0.05), Vector3(0.0, 0.62, 0.12), Vector3(90.0, 0.0, 0.0))


# ---------- the fence: a rope on wooden posts along both sides of the whole loop ----------

## One fence per side, each a single MultiMesh of posts and one generated rope mesh. The posts stand beside the kerb, a little
## apart from it, and are spaced evenly along their own side of the loop (the bends are longer on the outside than on the infield).
func _borders() -> void:
	var post_mesh := _lathe([[0.0, -0.1], [0.07, -0.1], [0.07, 0.8], [0.09, 0.84], [0.09, 0.9], [0.05, 0.99], [0.0, 1.0]], 10)
	var post_mat := _wood(Color("#b07a45"), 0.2, 0.35)
	var rope_mat := _striped(Color("#e8392f"), Color("#fff6e6"), 1.25, 1, 0.0, 0.0, 0.08)
	rope_mat.set_shader_parameter(&"roughness", 0.75)
	for side in [1.0, -1.0]:
		_border(side, post_mesh, post_mat, rope_mat)


## One side's fence. `side` is +1 for the outside of the loop and -1 for the infield.
func _border(side: float, post_mesh: Mesh, post_mat: Material, rope_mat: Material) -> void:
	var lateral: float = side * (Track.HALF_WIDTH + BORDER_OFFSET)
	var post_height := BORDER_POST_OUTSIDE if side > 0.0 else BORDER_POST_INFIELD
	var hang := post_height * 0.88
	# The line the posts stand on, sampled finely, with the distance along it.
	var samples := int(ceil(track.lap / 0.5))
	var line := PackedVector3Array()
	var dist := PackedFloat32Array()
	var total := 0.0
	for i in samples + 1:
		var o := track.frame_at(track.lap * float(i) / float(samples), lateral).origin
		o.y = 0.0
		if i > 0:
			total += o.distance_to(line[i - 1])
		line.append(o)
		dist.append(total)
	var count := maxi(int(round(total / BORDER_SPACING)), 3)
	var spacing := total / float(count)
	# Posts half a step off the finish line, so none stands in the gate.
	var stops := PackedVector3Array()
	var cursor := 0
	for k in count * BORDER_SUBDIVISIONS + 1:
		var target := (float(k) / float(BORDER_SUBDIVISIONS) + 0.5) * spacing
		var wrapped := fposmod(target, total)
		if k > 0 and wrapped < dist[cursor]:
			cursor = 0
		while cursor < samples - 1 and dist[cursor + 1] < wrapped:
			cursor += 1
		var span := maxf(dist[cursor + 1] - dist[cursor], 0.0001)
		stops.append(line[cursor].lerp(line[cursor + 1], clampf((wrapped - dist[cursor]) / span, 0.0, 1.0)))
	# Posts: every BORDER_SUBDIVISIONS-th stop.
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = post_mesh
	multi.instance_count = count
	var rope_points := PackedVector3Array()
	for k in count:
		var post_at := stops[k * BORDER_SUBDIVISIONS]
		multi.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(1.2, post_height, 1.2)), post_at))
		if side > 0.0 and (k == int(float(count) * 0.27) or k == int(float(count) * 0.68)):
			perch_spots.append(post_at + Vector3(0.0, post_height, 0.0))
	for k in count * BORDER_SUBDIVISIONS + 1:
		var t := float(k % BORDER_SUBDIVISIONS) / float(BORDER_SUBDIVISIONS)
		rope_points.append(stops[k] + Vector3(0.0, hang - BORDER_ROPE_SAG * sin(t * PI), 0.0))
	var posts := MultiMeshInstance3D.new()
	posts.multimesh = multi
	posts.material_override = post_mat
	# Fine fence posts only speckle the kerb beside them with shadow.
	posts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(posts)
	var rope := MeshInstance3D.new()
	rope.mesh = _rope_mesh(rope_points)
	rope.material_override = rope_mat
	# A rope this thin only makes the kerb beneath it speckle with shadow.
	rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rope)


## A thin round tube along a closed loop of points (the last point is the first, so the rope shuts on itself). UV x runs round
## the tube and UV y is the length along it in metres, so the stripes keep a steady size however the rope bends.
func _rope_mesh(points: PackedVector3Array) -> ArrayMesh:
	var sides := 6
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var count := points.size()
	var run := 0.0
	for i in count:
		var prev := points[(i - 1 + count - 1) % (count - 1)] if i == 0 else points[i - 1]
		var next := points[1] if i == count - 1 else points[mini(i + 1, count - 1)]
		var dir := (next - prev).normalized()
		var side_v := dir.cross(Vector3.UP).normalized()
		var up_v := side_v.cross(dir).normalized()
		if i > 0:
			run += points[i].distance_to(points[i - 1])
		for k in sides + 1:
			var a := TAU * float(k) / float(sides)
			var n := side_v * cos(a) + up_v * sin(a)
			verts.append(points[i] + n * BORDER_ROPE_RADIUS)
			normals.append(n)
			uvs.append(Vector2(float(k) / float(sides), run))
	for i in count - 1:
		for k in sides:
			var a := i * (sides + 1) + k
			var b := a + sides + 1
			indices.append_array([a, b, a + 1, a + 1, b, b + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


# ---------- the pier ----------

func _pier() -> void:
	var base := track.frame_at(PIER_AT, PIER_START)
	var out := base.basis.x
	var along := base.basis.z
	var dir := (out * cos(deg_to_rad(PIER_TURN)) + along * sin(deg_to_rad(PIER_TURN))).normalized()
	var across := Vector3.UP.cross(dir).normalized()
	var origin := Vector3(base.origin.x, 0.0, base.origin.z)
	var holder := Node3D.new()
	holder.transform = Transform3D(Basis(across, Vector3.UP, dir), origin)
	add_child(holder)
	# The verge's props keep off the pier's land end.
	for i in 4:
		_claim(origin + dir * (3.5 * float(i)), 3.4)
	var deck_mat := ShaderMaterial.new()
	deck_mat.shader = BOARDS_SHADER
	var post_mat := _wood(Color("#6e4a2b"), 0.3, 0.4)
	var rail_mat := _wood(Color("#c79a62"), 0.2, 0.3)
	var half := 1.8
	_part(holder, _box(Vector3(half * 2.0, 0.18, PIER_LENGTH)), deck_mat, Vector3(0.0, PIER_DECK - 0.09, PIER_LENGTH * 0.5))
	# Steps up at the land end.
	for i in 3:
		_part(holder, _box(Vector3(half * 2.0, 0.2, 0.5)), deck_mat, Vector3(0.0, 0.1 + 0.28 * float(i), -0.25 - 0.5 * float(2 - i)))
	# Pilings from the sea floor to the deck, a pair every 3.2 m, and rail posts above.
	var piles := MultiMesh.new()
	piles.transform_format = MultiMesh.TRANSFORM_3D
	piles.mesh = _cylinder(0.15, 0.17, 1.0, 10)
	var rows := int(PIER_LENGTH / 3.2)
	piles.instance_count = (rows + 1) * 2
	var posts := MultiMesh.new()
	posts.transform_format = MultiMesh.TRANSFORM_3D
	posts.mesh = _cylinder(0.05, 0.05, 1.0, 8)
	posts.instance_count = (rows + 1) * 2
	for r in rows + 1:
		for s in 2:
			var x := half - 0.35 if s == 1 else -(half - 0.35)
			var z := 0.6 + float(r) * 3.2
			var world := holder.transform * Vector3(x, 0.0, z)
			var floor_y := _land_height(_lateral_of(world), world)
			var low := maxf(floor_y - 0.3, SEA_LEVEL - 0.12)
			var h := PIER_DECK - 0.18 - low
			piles.set_instance_transform(r * 2 + s, Transform3D(Basis.from_scale(Vector3(1.0, h, 1.0)), Vector3(x, low + h * 0.5, z)))
			posts.set_instance_transform(r * 2 + s, Transform3D(Basis.from_scale(Vector3(1.0, 0.85, 1.0)), Vector3(x * 1.0 + (0.1 if s == 0 else -0.1), PIER_DECK + 0.42, z)))
	var pile_holder := MultiMeshInstance3D.new()
	pile_holder.multimesh = piles
	pile_holder.material_override = post_mat
	holder.add_child(pile_holder)
	var post_holder := MultiMeshInstance3D.new()
	post_holder.multimesh = posts
	post_holder.material_override = rail_mat
	holder.add_child(post_holder)
	for s in [-1.0, 1.0]:
		var x: float = s * (half - 0.25)
		_part(holder, _box(Vector3(0.09, 0.07, PIER_LENGTH)), rail_mat, Vector3(x, PIER_DECK + 0.84, PIER_LENGTH * 0.5))
		_part(holder, _box(Vector3(0.06, 0.05, PIER_LENGTH)), rail_mat, Vector3(x, PIER_DECK + 0.42, PIER_LENGTH * 0.5))
	# The pavilion at the end: a wider platform, four posts and a round striped roof.
	var end := PIER_LENGTH + 4.2
	_part(holder, _box(Vector3(9.0, 0.2, 8.4)), deck_mat, Vector3(0.0, PIER_DECK - 0.1, end))
	for cx in [-3.8, 3.8]:
		for cz in [-3.4, 3.4]:
			var world := holder.transform * Vector3(cx, 0.0, end + cz)
			var low := maxf(_land_height(_lateral_of(world), world) - 0.3, SEA_LEVEL - 0.12)
			var h := PIER_DECK - 0.2 - low
			_part(holder, _cylinder(0.18, 0.2, h, 10), post_mat, Vector3(cx, low + h * 0.5, end + cz))
	var white := _std(Color("#fff6e6"), 0.45)
	for cx in [-3.0, 3.0]:
		for cz in [-2.6, 2.6]:
			_part(holder, _cylinder(0.1, 0.1, 2.9, 10), white, Vector3(cx, PIER_DECK + 1.45, end + cz))
	var roof := _lathe([[0.0, 0.0], [4.6, 0.0], [4.7, 0.1], [3.4, 0.55], [1.2, 1.15], [0.0, 1.5]], 32)
	_part(holder, roof, _striped(Color("#ff5a4f"), Color("#fff6e6"), 8.0, 0, 0.0, 0.0, 0.03), Vector3(0.0, PIER_DECK + 2.9, end))
	_part(holder, _sphere(0.2, 1.0, 12), _std(Color("#ffd23a"), 0.4), Vector3(0.0, PIER_DECK + 4.5, end))
	_part(holder, _box(Vector3(2.4, 1.0, 1.2)), _std(Color("#fff0cf"), 0.6), Vector3(0.0, PIER_DECK + 0.5, end + 0.5))
	_part(holder, _box(Vector3(2.7, 0.14, 1.5)), _std(Color("#27b8c4"), 0.5), Vector3(0.0, PIER_DECK + 1.1, end + 0.3))
	# Two benches on the pier's deck and a lamp on the rail.
	for z in [16.0, 40.0]:
		_part(holder, _box(Vector3(1.2, 0.08, 0.4)), rail_mat, Vector3(-half + 0.7, PIER_DECK + 0.5, z))
		_part(holder, _box(Vector3(1.2, 0.5, 0.06)), rail_mat, Vector3(-half + 0.55, PIER_DECK + 0.78, z - 0.2))


## The lateral offset from the track of a world position, roughly: the distance to the nearest point on the loop, sampled.
func _lateral_of(world: Vector3) -> float:
	var best := 1.0e9
	var at := 0.0
	while at < track.lap:
		var o := track.frame_at(at, 0.0).origin
		var d := Vector2(o.x - world.x, o.z - world.z).length()
		if d < best:
			best = d
		at += 6.0
	return best


# ---------- the finish gate and the finish zone's marks ----------

func _gate() -> void:
	var f0 := track.frame_at(0.0, 0.0)
	# The chequered strip across the boardwalk.
	var strip := PlaneMesh.new()
	strip.size = Vector2(Track.HALF_WIDTH * 2.0, 1.6)
	var checker := ShaderMaterial.new()
	checker.shader = CHECKER_SHADER
	checker.set_shader_parameter(&"columns", 14.0)
	checker.set_shader_parameter(&"rows", 2.0)
	var strip_node := _part(self, strip, checker, f0.origin + Vector3(0.0, 0.04, 0.0), Vector3.ZERO, Vector3.ONE, false)
	strip_node.transform = Transform3D(f0.basis, f0.origin + Vector3(0.0, 0.04, 0.0))
	# The two tall posts: painted white with a red cap.
	var post_mesh := _lathe([[0.0, -0.1], [0.17, -0.1], [0.14, 0.0], [0.13, GATE_HEIGHT - 0.15], [0.17, GATE_HEIGHT - 0.1], [0.17, GATE_HEIGHT], [0.1, GATE_HEIGHT + 0.12], [0.0, GATE_HEIGHT + 0.16]], 14)
	var paint := _wood(Color("#f6efe0"), 0.5, 0.12)
	var cap_mat := _std(Color("#e63946"), 0.35, 0.6)
	var tops: Array[Vector3] = []
	for side in [-1.0, 1.0]:
		var f := track.frame_at(0.0, side * GATE_LATERAL)
		_part(self, post_mesh, paint, f.origin)
		var cap := _part(self, _sphere(0.2, 1.0, 14), cap_mat, f.origin + Vector3(0.0, GATE_HEIGHT + 0.2, 0.0))
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tops.append(f.origin + Vector3(0.0, BUNTING_HEIGHT, 0.0))
	# The bunting line between them, and the pennants hung from it.
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	var steps := 24
	for i in steps + 1:
		var t := float(i) / float(steps)
		var p := tops[0].lerp(tops[1], t)
		p.y -= BUNTING_SAG * sin(t * PI)
		points.append(p)
		radii.append(0.03)
	_part(self, Lathe.tube(points, radii, 8), _std(Color("#4a3b2a"), 0.8), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	var pennant := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.22, 0.0, 0.0), Vector3(0.22, 0.0, 0.0), Vector3(0.0, -0.58, 0.0)])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	pennant.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var colours := [Color("#ff4f5e"), Color("#ffd23a"), Color("#27b8c4"), Color("#ff8a3d"), Color("#4aa3f0"), Color("#ff6fae"), Color("#7ed957")]
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = pennant
	multi.instance_count = BUNTING_COUNT
	for i in BUNTING_COUNT:
		var t := (float(i) + 1.0) / float(BUNTING_COUNT + 1)
		var p := tops[0].lerp(tops[1], t)
		p.y -= BUNTING_SAG * sin(t * PI) + 0.02
		var yaw := deg_to_rad(40.0) * (1.0 if i % 2 == 0 else -1.0)
		var basis := f0.basis * Basis(Vector3.UP, PI * 0.5 + yaw)
		multi.set_instance_transform(i, Transform3D(basis, p))
		multi.set_instance_color(i, colours[i % colours.size()])
	var flags := MultiMeshInstance3D.new()
	flags.multimesh = multi
	var pennant_mat := ShaderMaterial.new()
	pennant_mat.shader = PENNANT_SHADER
	flags.material_override = pennant_mat
	flags.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flags)
	# A chequered banner on the outside post only, facing the infield where the camera is: a red frame round black and white squares.
	var out_post := track.frame_at(0.0, GATE_LATERAL)
	var facing := Basis(f0.basis.z, Vector3.UP, -f0.basis.x)
	var banner := Node3D.new()
	banner.transform = Transform3D(facing, out_post.origin + f0.basis.z * -1.55 + Vector3(0.0, 3.55, 0.0) - f0.basis.x * 0.12)
	add_child(banner)
	_part(banner, _box(Vector3(3.3, 1.0, 0.06)), _std(Color("#c92b3c"), 0.45, 0.5), Vector3.ZERO)
	var squares := PlaneMesh.new()
	squares.size = Vector2(3.1, 0.8)
	var banner_checker := ShaderMaterial.new()
	banner_checker.shader = CHECKER_SHADER
	banner_checker.set_shader_parameter(&"columns", 12.0)
	banner_checker.set_shader_parameter(&"rows", 3.0)
	# The plane's normal is +Y; turn it to face the banner's front (+Z). Its U runs along the banner, V down it.
	_part(banner, squares, banner_checker, Vector3(0.0, 0.0, 0.034), Vector3(90.0, 0.0, 0.0), Vector3.ONE, false)
	# Two ties holding the banner to the post.
	for dz in [-0.2, 0.2]:
		_part(self, _cylinder(0.02, 0.02, 0.4, 6), _std(Color("#4a3b2a"), 0.8), out_post.origin + Vector3(0.0, 3.55 + dz * 0.0, 0.0) - f0.basis.x * 0.06 - f0.basis.z * (0.1 + dz), Vector3(0.0, 0.0, 90.0))


## The start of the finish zone: a thin white painted line across the strip and a small flag on a post at each end, just
## beyond the fence.
func _finish_zone() -> void:
	var at := track.lap - RubberBand.FINISH_ZONE_METRES
	var f := track.frame_at(at, 0.0)
	var line := PlaneMesh.new()
	line.size = Vector2(Track.HALF_WIDTH * 2.0, 0.34)
	var paint := _std(Color("#ffffff"), 0.55, 0.3)
	var line_node := _part(self, line, paint, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	line_node.transform = Transform3D(f.basis, f.origin + Vector3(0.0, 0.04, 0.0))
	var pole_mat := _std(Color("#f6efe0"), 0.5)
	# On the infield side the post and its flag stay under 0.8 m, so they never rise into the camera's view of the racers.
	var specs := [[-1.0, 0.56, 0.22, 0.34, Color("#ff7a2f")], [1.0, 1.5, 0.5, 0.75, Color("#ff7a2f")]]
	for spec: Array in specs:
		var g := track.frame_at(at, float(spec[0]) * (Track.HALF_WIDTH + BORDER_OFFSET + 0.9))
		var height: float = spec[1]
		var pole := _part(self, _cylinder(0.02, 0.025, height, 8), pole_mat, g.origin + Vector3(0.0, height * 0.5, 0.0))
		pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var flag := _part(self, flag_mesh, _flag_material(spec[4]), g.origin + Vector3(0.0, height, 0.0), Vector3.ZERO, Vector3(float(spec[3]), float(spec[2]) / 0.7, 1.0), false)
		flag.transform = Transform3D(g.basis * Basis(Vector3.UP, -PI * 0.5) * Basis.from_scale(Vector3(float(spec[3]), float(spec[2]) / 0.7, 1.0)), g.origin + Vector3(0.0, height, 0.0))


# ---------- the gulls ----------

func _gull_model(folded: bool) -> Flyer:
	var flyer := Flyer.new()
	var root := Node3D.new()
	add_child(root)
	flyer.root = root
	var white := _std(Color("#fbfbf8"), 0.55, 0.4)
	var grey := _std(Color("#9aa8b8"), 0.6, 0.3)
	var ink := _std(Color("#3b4452"), 0.6, 0.3)
	var gold := _std(Color("#ffb21e"), 0.45, 0.5)
	var body := _part(root, _sphere(0.15, 1.0, 16), white)
	body.scale = Vector3(0.85, 0.8, 2.1)
	var neck := Node3D.new()
	neck.position = Vector3(0.0, 0.05, -0.27)
	root.add_child(neck)
	flyer.head = neck
	_part(neck, _sphere(0.085, 1.0, 14), white, Vector3(0.0, 0.03, -0.04))
	_part(neck, _cylinder(0.0, 0.026, 0.13, 8), gold, Vector3(0.0, 0.02, -0.15), Vector3(-90.0, 0.0, 0.0))
	_part(neck, _sphere(0.014, 1.0, 8), ink, Vector3(0.04, 0.06, -0.08))
	_part(neck, _sphere(0.014, 1.0, 8), ink, Vector3(-0.04, 0.06, -0.08))
	var tail := _part(root, _sphere(0.1, 1.0, 12), white, Vector3(0.0, 0.0, 0.36))
	tail.scale = Vector3(0.9, 0.18, 1.5)
	for side in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.position = Vector3(side * 0.09, 0.05, -0.04)
		root.add_child(wing)
		var inner := _part(wing, _sphere(0.2, 1.0, 14), grey, Vector3(side * 0.24, 0.0, 0.0))
		inner.scale = Vector3(1.4, 0.07, 0.62)
		var outer := Node3D.new()
		outer.position = Vector3(side * 0.5, 0.0, 0.0)
		wing.add_child(outer)
		var tip := _part(outer, _sphere(0.2, 1.0, 12), ink, Vector3(side * 0.2, 0.0, 0.03))
		tip.scale = Vector3(1.0, 0.06, 0.4)
		if folded:
			wing.rotation_degrees = Vector3(0.0, 0.0, -side * 78.0)
			outer.rotation_degrees = Vector3(0.0, 0.0, -side * 18.0)
		if side < 0.0:
			flyer.wing_l = wing
			flyer.tip_l = outer
		else:
			flyer.wing_r = wing
			flyer.tip_r = outer
	for side in [-1.0, 1.0]:
		var leg := _part(root, _cylinder(0.012, 0.012, 0.2, 6), gold, Vector3(side * 0.045, -0.15, 0.04))
		leg.visible = folded
	for node in root.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return flyer


func _gulls() -> void:
	# Circling gulls: over the sea beyond the loop and high over the track itself.
	for i in GULLS:
		var flyer := _gull_model(false)
		var over_loop := i % 3 == 2
		var progress := (float(i) + rng.randf_range(0.0, 0.7)) * track.lap / float(GULLS)
		var lateral := rng.randf_range(-2.0, 10.0) if over_loop else rng.randf_range(28.0, 52.0)
		flyer.centre = track.frame_at(progress, lateral).origin
		flyer.radius = rng.randf_range(7.0, 16.0)
		flyer.height = rng.randf_range(14.0, 20.0) if over_loop else rng.randf_range(7.0, 15.0)
		flyer.speed = rng.randf_range(4.5, 7.0)
		flyer.phase = rng.randf() * TAU
		flyer.turn = 1.0 if rng.randf() < 0.5 else -1.0
		flyer.rate = rng.randf_range(4.5, 6.0)
		flyer.root.scale = Vector3.ONE * rng.randf_range(1.5, 2.0)
		flyers.append(flyer)
	# Two perched on rope posts.
	for spot in perch_spots:
		var flyer := _gull_model(true)
		flyer.perched = true
		flyer.centre = spot + Vector3(0.0, 0.22, 0.0)
		flyer.phase = rng.randf() * TAU
		flyer.root.scale = Vector3.ONE * 1.8
		flyer.root.position = flyer.centre
		flyer.root.rotation.y = rng.randf() * TAU
		flyers.append(flyer)


func _fly(flyer: Flyer) -> void:
	if flyer.perched:
		flyer.head.rotation.y = sin(clock * 0.6 + flyer.phase) * 0.6
		flyer.head.position.z = -0.27 + sin(clock * 1.7 + flyer.phase) * 0.012
		return
	var angle := flyer.phase + flyer.turn * clock * flyer.speed / flyer.radius
	var at := flyer.centre + Vector3(cos(angle) * flyer.radius, flyer.height + sin(clock * 0.5 + flyer.phase) * 0.8, sin(angle) * flyer.radius)
	var tangent := Vector3(-sin(angle), 0.0, cos(angle)) * flyer.turn
	var bank := -0.35 * flyer.turn
	var up := Vector3.UP.rotated(tangent, bank)
	var z := -tangent
	var x := up.cross(z).normalized()
	var y := z.cross(x).normalized()
	var scale_by := flyer.root.scale
	flyer.root.transform = Transform3D(Basis(x, y, z).scaled(scale_by), at)
	# Flaps come in bursts between long glides.
	var burst := smoothstep(-0.3, 0.5, sin(clock * 0.35 + flyer.phase * 1.7))
	var flap := sin(clock * flyer.rate + flyer.phase)
	var lift := (flap * 0.55 * burst) + 0.1 * (1.0 - burst)
	flyer.wing_l.rotation.z = -lift
	flyer.wing_r.rotation.z = lift
	flyer.tip_l.rotation.z = -lift * 0.7 - 0.1
	flyer.tip_r.rotation.z = lift * 0.7 + 0.1
