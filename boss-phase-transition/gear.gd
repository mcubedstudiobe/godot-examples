class_name Gear
extends RefCounted
## What the plushes wear and hold, built from a lathe, a tube along a curve and a few primitives: the boss's horned
## helmet and foam club, the knight's helmet, steel sword and shield.

const FOAM_SHADER := preload("res://foam.gdshader")


static func gloss(color: Color, roughness := 0.32, clearcoat := 0.7, metallic := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	material.clearcoat_enabled = clearcoat > 0.0
	material.clearcoat = clearcoat
	material.clearcoat_roughness = 0.25
	material.rim_enabled = true
	material.rim = 0.35
	material.rim_tint = 0.5
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


static func cloth(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	material.rim_enabled = true
	material.rim = 0.3
	material.rim_tint = 0.6
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


static func part(parent: Node3D, mesh: Mesh, material: Material, at: Vector3, turn := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	if mesh is ArrayMesh:
		mesh.surface_set_material(0, material)
	else:
		mesh.material = material
	node.mesh = mesh
	node.position = at
	node.rotation_degrees = turn
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


static func sphere(radius: float, squash := 1.0) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0 * squash
	mesh.radial_segments = 40
	mesh.rings = 24
	return mesh


static func box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func _profile(points: Array) -> PackedVector2Array:
	var profile := PackedVector2Array()
	for p in points:
		profile.append(Vector2(p[0], p[1]))
	return profile


## A smooth tube along a list of points, thick by the matching radii: a horn, a plume.
static func tube(centres: Array[Vector3], radii: Array[float], sides := 14) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[PackedVector3Array] = []
	var normals: Array[PackedVector3Array] = []
	var up := Vector3.FORWARD
	for i in centres.size():
		var along := (centres[mini(i + 1, centres.size() - 1)] - centres[maxi(i - 1, 0)]).normalized()
		var side := along.cross(up).normalized()
		if side.length() < 0.01:
			up = Vector3.UP
			side = along.cross(up).normalized()
		up = side.cross(along).normalized()
		var ring := PackedVector3Array()
		var normal := PackedVector3Array()
		for s in sides:
			var a := TAU * float(s) / sides
			var n := side * cos(a) + up * sin(a)
			ring.append(centres[i] + n * radii[i])
			normal.append(n)
		rings.append(ring)
		normals.append(normal)
	for i in centres.size() - 1:
		for s in sides:
			var s2 := (s + 1) % sides
			var quad := [[i, s], [i + 1, s], [i + 1, s2], [i, s2]]
			var order := [0, 1, 2, 0, 2, 3]
			for k in order:
				var v: Array = quad[k]
				st.set_normal(normals[v[0]][v[1]])
				st.add_vertex(rings[v[0]][v[1]])
	return st.commit()


# ---- the boss ----

## The boss helmet sits this far above the head and is tipped back this many degrees, so the brim clears both eyes and
## the angry lids.
const HELMET_LIFT := 0.04
const HELMET_TILT := 12.0


## The boss's helmet: an iron dome with a bronze rim and a brass stud on the crown, and a horn on each side. In the
## plush's own space, sitting on the top of the head.
static func make_horned_helmet() -> Node3D:
	var helmet := Node3D.new()
	helmet.name = "HornedHelmet"
	var iron := gloss(Color("#2c2f3b"), 0.38, 0.5, 0.65)
	var bronze := gloss(Color("#c58a35"), 0.3, 0.6, 0.75)
	var bone := gloss(Color("#a8946c"), 0.6, 0.2)
	var dome := _profile([[0.5, 0.0], [0.51, 0.06], [0.49, 0.14], [0.43, 0.22], [0.34, 0.29], [0.22, 0.34], [0.1, 0.365], [0.0, 0.37]])
	part(helmet, Lathe.revolve(dome, 44), iron, Vector3(0.0, HELMET_LIFT + 0.93, -0.03), Vector3(-HELMET_TILT, 0.0, 0.0))
	var rim := TorusMesh.new()
	rim.inner_radius = 0.46
	rim.outer_radius = 0.54
	rim.rings = 48
	rim.ring_segments = 18
	var band := part(helmet, rim, bronze, Vector3(0.0, HELMET_LIFT + 0.95, -0.03), Vector3(-HELMET_TILT, 0.0, 0.0), false)
	band.scale = Vector3(1.0, 0.7, 0.8)
	part(helmet, sphere(0.045, 1.0), bronze, Vector3(0.0, HELMET_LIFT + 1.31, -0.025))
	for side in [-1.0, 1.0]:
		var centres: Array[Vector3] = []
		var radii: Array[float] = []
		for i in 13:
			var t := float(i) / 12.0
			# Out from the side of the helmet, up and then in at the tip.
			centres.append(Vector3(side * (0.46 + 0.3 * sin(t * 1.35)), HELMET_LIFT + 1.02 + 0.34 * t * t + 0.08 * t, -0.04 + 0.02 * t))
			radii.append(0.065 * (1.0 - t) + 0.012)
		part(helmet, tube(centres, radii), bone, Vector3.ZERO)
		part(helmet, sphere(0.1, 1.0), bronze, Vector3(side * 0.46, HELMET_LIFT + 1.02, -0.04))
	return helmet


## The foam club in the hand bone's frame: the grip runs along +Y, the head is at the far end. Soft stripes on a
## fat rounded head, so it looks like a toy and still reads from far away.
## The club mesh runs from just below the grip to the head: this long, in its own units.
const CLUB_PROFILE_LENGTH := 1.14


static func make_club() -> Node3D:
	var club := Node3D.new()
	club.name = "FoamClub"
	var body := _profile([
		[0.0, -0.08], [0.034, -0.075], [0.04, -0.03], [0.036, 0.1], [0.04, 0.3], [0.07, 0.46], [0.115, 0.58],
		[0.155, 0.7], [0.168, 0.82], [0.155, 0.93], [0.11, 1.01], [0.05, 1.05], [0.0, 1.06],
	])
	var material := ShaderMaterial.new()
	material.shader = FOAM_SHADER
	part(club, Lathe.revolve(body, 36), material, Vector3.ZERO)
	var tip := Node3D.new()
	tip.name = "Tip"
	tip.position = Vector3(0.0, 0.88, 0.0)
	club.add_child(tip)
	return club


# ---- the knight ----

## The knight's helmet: a steel pot with a brim above the eyes, a cheek-free open face and a short red plume.
static func make_knight_helmet() -> Node3D:
	var helmet := Node3D.new()
	helmet.name = "KnightHelmet"
	var steel := gloss(Color("#a9b2c4"), 0.3, 0.6, 0.8)
	var trim := gloss(Color("#e0b341"), 0.3, 0.5, 0.7)
	var dome := _profile([[0.49, 0.0], [0.5, 0.05], [0.47, 0.13], [0.4, 0.21], [0.3, 0.27], [0.17, 0.31], [0.0, 0.325]])
	part(helmet, Lathe.revolve(dome, 44), steel, Vector3(0.0, 0.95, 0.0), Vector3(-7.0, 0.0, 0.0))
	var rim := TorusMesh.new()
	rim.inner_radius = 0.455
	rim.outer_radius = 0.525
	rim.rings = 48
	rim.ring_segments = 18
	var band := part(helmet, rim, trim, Vector3(0.0, 0.965, 0.0), Vector3(-7.0, 0.0, 0.0), false)
	band.scale = Vector3(1.0, 0.7, 0.8)
	var centres: Array[Vector3] = []
	var radii: Array[float] = []
	for i in 10:
		var t := float(i) / 9.0
		centres.append(Vector3(0.0, 1.27 + 0.2 * sin(t * 1.9), -0.02 - 0.3 * t))
		radii.append(0.07 * (1.0 - 0.6 * t))
	part(helmet, tube(centres, radii), cloth(Color("#d23a35")), Vector3.ZERO)
	return helmet


## The knight's steel sword in the hand bone's frame: the grip runs along +Y and the flat blade after a cross guard.
## The sword mesh runs from the pommel to the tip of the blade: this long, in its own units.
const SWORD_PROFILE_LENGTH := 0.84


static func make_sword() -> Node3D:
	var sword := Node3D.new()
	sword.name = "Sword"
	var wood := gloss(Color("#dfe6f2"), 0.3, 0.6, 0.35)
	var dark := gloss(Color("#e0b341"), 0.3, 0.5, 0.8)
	part(sword, box(Vector3(0.05, 0.22, 0.05)), cloth(Color("#8f2a2a")), Vector3(0.0, 0.0, 0.0))
	part(sword, sphere(0.045, 1.0), dark, Vector3(0.0, -0.12, 0.0))
	part(sword, box(Vector3(0.26, 0.045, 0.07)), dark, Vector3(0.0, 0.13, 0.0))
	part(sword, box(Vector3(0.115, 0.56, 0.03)), wood, Vector3(0.0, 0.43, 0.0))
	part(sword, sphere(0.0475, 0.6), wood, Vector3(0.0, 0.71, 0.0)).scale = Vector3(1.0, 0.8, 0.3)
	var tip := Node3D.new()
	tip.name = "Tip"
	tip.position = Vector3(0.0, 0.7, 0.0)
	sword.add_child(tip)
	return sword


## A round shield with a steel rim and a painted blue face with a cream cross, facing along +Z.
static func make_shield() -> Node3D:
	var shield := Node3D.new()
	shield.name = "Shield"
	var wood := cloth(Color("#a5642c"))
	var steel := gloss(Color("#a9b2c4"), 0.32, 0.5, 0.8)
	var blue := gloss(Color("#2a56a8"), 0.45, 0.4)
	var cream := gloss(Color("#f2e6c0"), 0.5, 0.3)
	var face := _profile([[0.0, 0.05], [0.14, 0.045], [0.26, 0.025], [0.31, 0.0]])
	var disc := part(shield, Lathe.revolve(face, 40), blue, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
	disc.name = "Face"
	var back := _profile([[0.0, -0.03], [0.3, -0.03]])
	part(shield, Lathe.revolve(back, 40), wood, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
	var rim := TorusMesh.new()
	rim.inner_radius = 0.285
	rim.outer_radius = 0.335
	rim.rings = 48
	rim.ring_segments = 14
	part(shield, rim, steel, Vector3(0.0, 0.0, 0.0), Vector3(90.0, 0.0, 0.0), false).scale = Vector3(1.0, 1.0, 1.0)
	part(shield, box(Vector3(0.07, 0.38, 0.02)), cream, Vector3(0.0, 0.0, 0.054))
	part(shield, box(Vector3(0.28, 0.07, 0.02)), cream, Vector3(0.0, 0.06, 0.054))
	part(shield, sphere(0.05, 0.6), steel, Vector3(0.0, 0.0, 0.06))
	return shield
