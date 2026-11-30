extends RefCounted
## Everything in the cave that is not rock: the sword, the hat, the gold, the barrels and the
## materials they share. Every surface is a smooth mesh with plenty of segments, built from
## primitives, so there are no facets to catch the light wrongly.

const WOOD := preload("res://wood.gdshader")
const GLOW := preload("res://glow.gdshader")
const GOLD := Color("#ffc23d")


static func material(colour: Color, rough := 0.5, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.metallic = metal
	return m


static func gloss(colour: Color, rough := 0.28) -> StandardMaterial3D:
	var m := material(colour, rough)
	m.clearcoat_enabled = true
	m.clearcoat = 0.7
	m.clearcoat_roughness = 0.18
	return m


static func glow(colour: Color, energy: float) -> StandardMaterial3D:
	var m := material(colour, 0.4)
	m.emission_enabled = true
	m.emission = colour
	m.emission_energy_multiplier = energy
	return m


static func metal(colour: Color, rough := 0.28) -> StandardMaterial3D:
	var m := material(colour, rough, 1.0)
	m.metallic_specular = 0.9
	return m


## Polished gold: it reflects the bright sky overhead and holds a faint glow of its own, so a heap
## of it twinkles wherever the shaft of light touches.
static func gold(rough := 0.24) -> StandardMaterial3D:
	var m := metal(GOLD, rough)
	m.emission_enabled = true
	m.emission = Color("#ff9d1c")
	m.emission_energy_multiplier = 0.1
	return m


static func wood(a: Color, b: Color, planks := 5.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = WOOD
	m.set_shader_parameter(&"wood_a", a)
	m.set_shader_parameter(&"wood_b", b)
	m.set_shader_parameter(&"planks", planks)
	return m


## A round soft glow that faces the camera, as a mesh to hang anywhere.
static func halo(parent: Node3D, tint: Color, size: float, power := 2.0, at := Vector3.ZERO) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var m := ShaderMaterial.new()
	m.shader = GLOW
	m.set_shader_parameter(&"tint", tint)
	m.set_shader_parameter(&"power", power)
	var node := part(parent, quad, m, at)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static func part(parent: Node3D, mesh: Mesh, mat: Material, at := Vector3.ZERO,
		turn := Vector3.ZERO, scale := Vector3.ONE) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	if mesh is PrimitiveMesh:
		(mesh as PrimitiveMesh).material = mat
	else:
		node.material_override = mat
	node.mesh = mesh
	node.position = at
	node.rotation_degrees = turn
	node.scale = scale
	parent.add_child(node)
	return node


static func box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


static func cylinder(radius: float, height: float, top := -1.0, segments := 48) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = radius
	m.top_radius = radius if top < 0.0 else top
	m.height = height
	m.radial_segments = segments
	m.rings = 1
	return m


static func sphere(radius: float, segments := 48) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = segments
	m.rings = segments / 2
	return m


static func torus(inner: float, outer: float, segments := 64) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = segments
	m.ring_segments = 24
	return m


## A half barrel lying along X: the chest's lid. Its flat side is the underside, it spans `length`
## along X and `2 * radius` along Z (from z = 0 to z = 2 * radius), and its UV runs along X and
## around the arc, so the planks follow the curve. `rows` is the rings of the arc.
static func half_barrel(radius: float, length: float, rows := 40, columns := 6, inset := 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := radius + inset
	var verts: Array[Vector3] = []
	var norms: Array[Vector3] = []
	var uvs: Array[Vector2] = []
	for i in rows + 1:
		var u := float(i) / float(rows)
		var a := PI * u
		for j in columns + 1:
			var x := (float(j) / float(columns) - 0.5) * length
			verts.append(Vector3(x, sin(a) * r, radius - cos(a) * r))
			norms.append(Vector3(0.0, sin(a), -cos(a)))
			uvs.append(Vector2(float(j) / float(columns), u))
	for i in rows:
		for j in columns:
			var k := i * (columns + 1) + j
			for idx in [k, k + 1, k + columns + 1, k + 1, k + columns + 2, k + columns + 1]:
				st.set_normal(norms[idx])
				st.set_uv(uvs[idx])
				st.add_vertex(verts[idx])
	# The two ends: half discs facing out.
	for end in [-1.0, 1.0]:
		var x: float = end * length * 0.5
		for i in rows:
			var a0 := PI * float(i) / float(rows)
			var a1 := PI * float(i + 1) / float(rows)
			var centre := Vector3(x, 0.0, radius)
			var p0 := Vector3(x, sin(a0) * r, radius - cos(a0) * r)
			var p1 := Vector3(x, sin(a1) * r, radius - cos(a1) * r)
			var tri := [centre, p0, p1] if end > 0.0 else [centre, p1, p0]
			for p in tri:
				st.set_normal(Vector3(end, 0.0, 0.0))
				st.set_uv(Vector2(0.5 + p.z * 0.5, 0.5 + p.y))
				st.add_vertex(p)
	return st.commit()


## A flat blade tapering to a point: a diamond section with a central ridge, hard-edged on purpose
## so the bevels catch the light like real steel. It runs from y0 to y1 along +Y.
static func blade_mesh(y0: float, y1: float, width0: float, width1: float, thick: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip := Vector3(0.0, y1 + 0.09, 0.0)
	var yk := y1
	var base: Array[Vector3] = [Vector3(-width0 * 0.5, y0, 0.0), Vector3(0.0, y0, thick * 0.5),
			Vector3(width0 * 0.5, y0, 0.0), Vector3(0.0, y0, -thick * 0.5)]
	var top: Array[Vector3] = [Vector3(-width1 * 0.5, yk, 0.0), Vector3(0.0, yk, thick * 0.5 * 0.8),
			Vector3(width1 * 0.5, yk, 0.0), Vector3(0.0, yk, -thick * 0.5 * 0.8)]
	for i in 4:
		var j := (i + 1) % 4
		for p in [base[i], top[i], top[j], base[i], top[j], base[j]]:
			st.add_vertex(p)
		for p in [top[i], tip, top[j]]:
			st.add_vertex(p)
	st.generate_normals()
	return st.commit()


## The sword, in its own space: the pommel is the origin, the grip and blade run along +Y and the
## flat of the blade faces +Z. `Blade` is its steel material, so a reveal can make it glow.
static func make_sword() -> Node3D:
	var sword := Node3D.new()
	sword.name = "Sword"
	var steel := metal(Color("#dfe8f5"), 0.13)
	steel.emission_enabled = true
	steel.emission = Color("#ffc86b")
	steel.emission_energy_multiplier = 0.0
	sword.set_meta(&"steel", steel)
	var brass := gold(0.2)
	var leather := material(Color("#4a2a1a"), 0.55)
	var ruby := glow(Color("#e0203a"), 0.9)
	ruby.roughness = 0.12
	part(sword, sphere(0.042, 32), brass, Vector3(0.0, 0.0, 0.0))
	part(sword, sphere(0.02, 24), ruby, Vector3(0.0, -0.032, 0.0))
	part(sword, cylinder(0.027, 0.27, 0.025, 32), leather, Vector3(0.0, 0.16, 0.0))
	for i in 6:
		part(sword, torus(0.024, 0.031, 24), brass, Vector3(0.0, 0.05 + i * 0.04, 0.0))
	part(sword, sphere(0.034, 32), brass, Vector3(0.0, 0.31, 0.0))
	var guard := CapsuleMesh.new()
	guard.radius = 0.02
	guard.height = 0.34
	guard.radial_segments = 32
	part(sword, guard, brass, Vector3(0.0, 0.325, 0.0), Vector3(0.0, 0.0, 90.0))
	for side in [-1.0, 1.0]:
		part(sword, sphere(0.032, 32), brass, Vector3(0.17 * side, 0.325, 0.0))
	part(sword, sphere(0.026, 24), ruby, Vector3(0.0, 0.325, 0.04))
	part(sword, blade_mesh(0.34, 1.1, 0.095, 0.08, 0.03), steel)
	var halo_node := halo(sword, Color("#ffc86b"), 1.5, 2.4, Vector3(0.0, 0.62, 0.0))
	halo_node.name = "Halo"
	halo_node.set_instance_shader_parameter(&"alpha", 0.0)
	return sword


## The brim of a tricorn: a ring from the crown out to an edge that is pinned up between three
## corners, so the hat has three points. Corner 0 points along +Z (the front). Double sided, and
## coloured: felt across the brim and braid along its edge (vertex colour).
static func tricorn_brim(crown_radius: float, side_radius: float, corner_radius: float,
		side_lift: float, corner_drop: float, felt: Color, braid: Color, columns := 96, rows := 12) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rows + 1:
		var u := float(i) / float(rows)
		for j in columns + 1:
			var a := TAU * float(j) / float(columns)
			# 1 at each of the three corners, 0 half way between them.
			var w := 0.5 + 0.5 * cos(3.0 * (a - PI * 0.5))
			var edge := lerpf(side_radius, corner_radius, pow(w, 1.4))
			var lift := pow(1.0 - w, 1.2) * side_lift - pow(w, 2.0) * corner_drop
			var r := lerpf(crown_radius, edge, u)
			st.set_color(felt.lerp(braid, smoothstep(0.86, 0.93, u)))
			st.add_vertex(Vector3(r * cos(a), lift * u * u, r * sin(a)))
	for i in rows:
		for j in columns:
			var k := i * (columns + 1) + j
			for idx in [k, k + 1, k + columns + 1, k + 1, k + columns + 2, k + columns + 1]:
				st.add_index(idx)
	st.generate_normals()
	return st.commit()


## The pirate hat for the head bone: a small dark tricorn with gold braid along the brim and round
## the crown, and a button on the front point. No skull and no badge. The head bone's Y runs up and
## Z to the front.
static func make_tricorn() -> Node3D:
	var hat := Node3D.new()
	hat.name = "Tricorn"
	hat.position = Vector3(0.0, 0.5, 0.02)
	hat.rotation_degrees.x = -8.0
	var felt_colour := Color("#1b1620")
	var braid_colour := Color("#d6891c")
	var felt := material(Color.WHITE, 0.62)
	felt.vertex_color_use_as_albedo = true
	felt.vertex_color_is_srgb = true
	felt.cull_mode = BaseMaterial3D.CULL_DISABLED
	var dark := material(felt_colour, 0.62)
	var braid := gold(0.4)
	part(hat, tricorn_brim(0.33, 0.42, 0.8, 0.3, 0.04, felt_colour, braid_colour), felt, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 0.9))
	part(hat, cylinder(0.35, 0.22, 0.3, 64), dark, Vector3(0.0, 0.11, 0.0), Vector3.ZERO, Vector3(1.05, 1.0, 0.9))
	part(hat, sphere(0.3, 48), dark, Vector3(0.0, 0.22, 0.0), Vector3.ZERO, Vector3(1.0, 0.18, 0.86))
	part(hat, torus(0.325, 0.375, 64), braid, Vector3(0.0, 0.03, 0.0), Vector3.ZERO, Vector3(1.05, 0.5, 0.9))
	part(hat, sphere(0.035, 24), braid, Vector3(0.0, 0.07, 0.34))
	return hat


static func make_barrel(colour: Color) -> Node3D:
	var barrel := Node3D.new()
	barrel.name = "Barrel"
	var planks := wood(colour, colour.darkened(0.55), 7.0)
	var body := cylinder(0.3, 0.7, 0.3, 48)
	part(barrel, body, planks, Vector3(0.0, 0.35, 0.0))
	var belly := sphere(0.34, 48)
	part(barrel, belly, planks, Vector3(0.0, 0.35, 0.0), Vector3.ZERO, Vector3(1.0, 1.08, 1.0))
	var iron := metal(Color("#3b4048"), 0.4)
	for y in [0.1, 0.25, 0.45, 0.6]:
		var r := 0.335 - absf(y - 0.35) * 0.22
		part(barrel, torus(r - 0.012, r + 0.018, 48), iron, Vector3(0.0, y, 0.0))
	return barrel


## A cabochon gem: a glossy, glowing dome of a single colour.
static func make_gem(colour: Color, radius: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := sphere(radius, 24)
	var m := glow(colour, 0.55)
	m.roughness = 0.08
	m.clearcoat_enabled = true
	mesh.material = m
	node.mesh = mesh
	node.scale = Vector3(1.0, 0.7, 0.85)
	return node
