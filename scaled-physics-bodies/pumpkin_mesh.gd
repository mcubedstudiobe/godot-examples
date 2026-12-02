class_name PumpkinMesh
extends RefCounted
## The giant pumpkin's shape, built in code: a sphere pinched into RIBS lobes, with a dimple at the top and the bottom. It is cut into one "gore" per lobe
## (like the segments of an orange), so a slice can come away whole. Each gore has its skin and the two flat faces where it was cut.
## Every function takes the radius of the unsquashed pumpkin, so a mesh at scale one is a pumpkin of that radius.

const RIBS := 10
## How deep a groove between two ribs is, as a fraction of the radius.
const RIB_DEPTH := 0.09
## How much the poles are pressed in, and how wide the press is (a fraction of the radius, and a sine).
const DIMPLE := 0.12
const DIMPLE_WIDTH := 0.22
## Rows of points from the top to the bottom of a gore, and columns across it.
const RINGS := 18
const COLUMNS := 6
const SKIN := Color("#ff8a1d")
const RIND := Color("#f0711a")
const FLESH := Color("#ffd05a")


static var _skin: StandardMaterial3D
static var _flesh: StandardMaterial3D
static var _stem: StandardMaterial3D


## Glossy orange skin: the vertex colour darkens the grooves between the ribs.
static func skin_material() -> StandardMaterial3D:
	if _skin == null:
		_skin = StandardMaterial3D.new()
		_skin.albedo_color = SKIN
		_skin.vertex_color_use_as_albedo = true
		_skin.roughness = 0.42
		_skin.clearcoat_enabled = true
		_skin.clearcoat = 0.35
		_skin.clearcoat_roughness = 0.35
		_skin.emission_enabled = true
		_skin.emission = Color("#8a2a00")
		_skin.emission_energy_multiplier = 0.25
	return _skin


## The pale flesh of a cut face, brighter in the middle and orange at the rind.
static func flesh_material() -> StandardMaterial3D:
	if _flesh == null:
		_flesh = StandardMaterial3D.new()
		_flesh.vertex_color_use_as_albedo = true
		_flesh.roughness = 0.75
		_flesh.emission_enabled = true
		_flesh.emission = Color("#c06a10")
		_flesh.emission_energy_multiplier = 0.3
	return _flesh


static func stem_material() -> StandardMaterial3D:
	if _stem == null:
		_stem = StandardMaterial3D.new()
		_stem.albedo_color = Color("#6d6a2e")
		_stem.roughness = 0.9
	return _stem


## One point of the unit pumpkin: `theta` runs from the top (0) to the bottom (PI), `phi` goes round the vertical axis.
static func point(theta: float, phi: float, radius: float) -> Vector3:
	var s := sin(theta)
	var groove := 0.5 * (1.0 + cos(float(RIBS) * phi))
	var r := 1.0 - RIB_DEPTH * groove * pow(absf(s), 0.6)
	var c := cos(theta)
	var y := c - signf(c) * DIMPLE * exp(-pow(s / DIMPLE_WIDTH, 2.0))
	return Vector3(r * s * cos(phi), y, r * s * sin(phi)) * radius


static func groove_at(phi: float) -> float:
	return 0.5 * (1.0 + cos(float(RIBS) * phi))


## The surface's outward normal at a point, from the way the surface bends.
static func normal(theta: float, phi: float) -> Vector3:
	var e := 0.002
	var along_theta := point(theta + e, phi, 1.0) - point(theta - e, phi, 1.0)
	var along_phi := point(theta, phi + e, 1.0) - point(theta, phi - e, 1.0)
	if sin(theta) < 0.02:
		return Vector3.UP if theta < PI * 0.5 else Vector3.DOWN
	var n := along_phi.cross(along_theta).normalized()
	var here := point(theta, phi, 1.0)
	if n.dot(here - Vector3(0.0, here.y, 0.0)) < 0.0:
		n = -n
	return n


## One lobe, as a mesh with two surfaces: the skin (0) and the flesh of the two cut faces (1). Its origin is the pumpkin's centre.
static func gore(k: int, radius: float) -> ArrayMesh:
	var phi0 := TAU * float(k) / RIBS
	var phi1 := TAU * float(k + 1) / RIBS
	var skin := _Surface.new()
	for i in RINGS + 1:
		var theta := PI * float(i) / RINGS
		for j in COLUMNS + 1:
			var phi := lerpf(phi0, phi1, float(j) / COLUMNS)
			var g := groove_at(phi)
			var shade := 1.0 - 0.34 * g * pow(absf(sin(theta)), 0.6)
			skin.add(point(theta, phi, radius), normal(theta, phi), Color(shade, shade, shade))
	for i in RINGS:
		for j in COLUMNS:
			var a := i * (COLUMNS + 1) + j
			skin.quad(a, a + 1, a + COLUMNS + 2, a + COLUMNS + 1)
	var flesh := _Surface.new()
	for side in 2:
		var phi := phi0 if side == 0 else phi1
		var out := Vector3(sin(phi), 0.0, -cos(phi)) if side == 0 else Vector3(-sin(phi), 0.0, cos(phi))
		for i in RINGS + 1:
			var rim := point(PI * float(i) / RINGS, phi, radius)
			flesh.add(rim, out, RIND)
			flesh.add(Vector3(0.0, rim.y, 0.0), out, FLESH)
		for i in RINGS:
			flesh.quad(i * 2, i * 2 + 2, i * 2 + 3, i * 2 + 1)
		flesh.next_group()
	var mesh := ArrayMesh.new()
	skin.commit(mesh)
	flesh.commit(mesh)
	return mesh


## The whole pumpkin as one skin surface (every gore merged), for the ones that only sit about the fair.
static func whole(radius: float) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	for k in RIBS:
		var arrays := gore(k, radius).surface_get_arrays(0)
		var base := vertices.size()
		vertices.append_array(arrays[Mesh.ARRAY_VERTEX])
		normals.append_array(arrays[Mesh.ARRAY_NORMAL])
		colours.append_array(arrays[Mesh.ARRAY_COLOR])
		for i: int in arrays[Mesh.ARRAY_INDEX]:
			indices.append(base + i)
	var merged := []
	merged.resize(Mesh.ARRAY_MAX)
	merged[Mesh.ARRAY_VERTEX] = vertices
	merged[Mesh.ARRAY_NORMAL] = normals
	merged[Mesh.ARRAY_COLOR] = colours
	merged[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, merged)
	return mesh


## The stem: a short, fat, ribbed stalk that bends a little, brown at the cut end and green at the base.
static func stem(radius: float) -> ArrayMesh:
	var profile := PackedVector2Array()
	var steps := 9
	for i in steps + 1:
		var t := float(i) / steps
		var r := (0.085 + 0.05 * pow(1.0 - t, 3.0) - 0.012 * sin(t * PI)) * radius * 2.0
		profile.append(Vector2(r, t * 0.3 * radius * 2.0))
	profile.insert(0, Vector2(0.0, 0.0))
	profile.append(Vector2(0.0, 0.3 * radius * 2.0))
	return Lathe.mesh(profile, 14, true)


## Points on the pumpkin's surface for a collision hull: `count` gores from `first`, with the axis they meet on. A part of the pumpkin takes both of
## its cut edges, a whole pumpkin takes each rib once.
static func hull_points(radius: float, first := 0, count := RIBS) -> PackedVector3Array:
	var points := PackedVector3Array()
	var rings := 6
	var is_whole := count >= RIBS
	# A whole pumpkin takes the crest of each rib; a part takes both of its cut edges and its crest.
	var across: Array[float] = []
	if is_whole:
		across.append(0.5)
	else:
		across.append_array([0.0, 0.5, 1.0])
	for k in count:
		var phi0 := TAU * float((first + k) % RIBS) / RIBS
		for f in across:
			var phi := phi0 + TAU / RIBS * f
			for i in range(1, rings):
				points.append(point(PI * float(i) / rings, phi, radius))
	for i in range(0, rings + 1):
		var p := point(PI * float(i) / rings, 0.0, radius)
		points.append(Vector3(0.0, p.y, 0.0))
	return points


## The direction (from the centre) the middle of a gore faces.
static func gore_direction(k: int) -> Vector3:
	var phi := TAU * (float(k) + 0.5) / RIBS
	return Vector3(cos(phi), 0.0, sin(phi))


## Builds an ArrayMesh surface from points, normals and colours; faces are wound so that they face along their normals.
class _Surface:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	var base := 0

	func add(p: Vector3, n: Vector3, c: Color) -> void:
		vertices.append(p)
		normals.append(n)
		colours.append(c)

	func next_group() -> void:
		base = vertices.size()

	func quad(a: int, b: int, c: int, d: int) -> void:
		_tri(base + a, base + b, base + c)
		_tri(base + a, base + c, base + d)

	## Godot draws a face whose points run clockwise as seen from the front, so the face's own cross product must point against its normal.
	func _tri(a: int, b: int, c: int) -> void:
		var geometric := (vertices[b] - vertices[a]).cross(vertices[c] - vertices[a])
		var n := normals[a] + normals[b] + normals[c]
		if geometric.length_squared() < 0.0000001:
			return
		if geometric.dot(n) > 0.0:
			indices.append_array([a, c, b])
		else:
			indices.append_array([a, b, c])

	func commit(mesh: ArrayMesh) -> void:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colours
		arrays[Mesh.ARRAY_INDEX] = indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
