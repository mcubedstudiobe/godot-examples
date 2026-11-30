class_name Lathe
extends RefCounted
## Round things turned on a lathe: a profile of (radius, height) points spun about the vertical axis, with
## smooth normals taken from the profile, so a bat or a pot has no facets. A pot is also cut into shards
## along seams that two neighbouring shards share exactly, so the pieces fit back together.


## The outward normal of each profile point (radius, height), averaged over the segments that meet there.
static func profile_normals(profile: PackedVector2Array) -> PackedVector2Array:
	var normals := PackedVector2Array()
	for i in profile.size():
		var a := profile[maxi(i - 1, 0)]
		var b := profile[mini(i + 1, profile.size() - 1)]
		var tangent := (b - a).normalized()
		normals.append(Vector2(tangent.y, -tangent.x))
	return normals


## A whole surface of revolution. The profile runs from the bottom to the top.
static func revolve(profile: PackedVector2Array, segments := 36) -> ArrayMesh:
	var normals := profile_normals(profile)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := _arc_lengths(profile)
	for s in segments:
		var a0 := TAU * float(s) / segments
		var a1 := TAU * float(s + 1) / segments
		for i in profile.size() - 1:
			var corners := [[i, a0], [i + 1, a0], [i + 1, a1], [i, a1]]
			var verts: Array[Dictionary] = []
			for c in corners:
				verts.append(_vertex(profile, normals, along, c[0], c[1], TAU, 0.0))
			_quad(st, verts[0], verts[1], verts[2], verts[3])
	return st.commit()


## One sector of a thick shell: the outer and inner profiles (same number of points, bottom to top), the
## rows of points i0 to i1, and two seam functions that give the seam's angle at each height fraction. The
## result holds the mesh and the points that make its collision shape.
static func shell_sector(outer: PackedVector2Array, inner: PackedVector2Array, i0: int, i1: int,
		seam_a: Callable, seam_b: Callable, divisions: int) -> Dictionary:
	var n_out := profile_normals(outer)
	var n_in := profile_normals(inner)
	var along := _arc_lengths(outer)
	var last := outer.size() - 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points := PackedVector3Array()
	for i in range(i0, i1):
		var ta: float = float(i) / last
		var tb: float = float(i + 1) / last
		for d in divisions:
			var f0 := float(d) / divisions
			var f1 := float(d + 1) / divisions
			var a00 := lerpf(seam_a.call(ta), seam_b.call(ta), f0)
			var a01 := lerpf(seam_a.call(ta), seam_b.call(ta), f1)
			var a10 := lerpf(seam_a.call(tb), seam_b.call(tb), f0)
			var a11 := lerpf(seam_a.call(tb), seam_b.call(tb), f1)
			# The outer wall.
			_quad(st, _vertex(outer, n_out, along, i, a00, TAU, 0.0), _vertex(outer, n_out, along, i + 1, a10, TAU, 0.0),
					_vertex(outer, n_out, along, i + 1, a11, TAU, 0.0), _vertex(outer, n_out, along, i, a01, TAU, 0.0))
			# The inner wall faces the other way and is darker.
			_quad(st, _vertex(inner, n_in, along, i, a01, TAU, 1.0, true), _vertex(inner, n_in, along, i + 1, a11, TAU, 1.0, true),
					_vertex(inner, n_in, along, i + 1, a10, TAU, 1.0, true), _vertex(inner, n_in, along, i, a00, TAU, 1.0, true))
	# The cut faces are flat and pale: fresh clay where it broke.
	for side in 2:
		var seam: Callable = seam_a if side == 0 else seam_b
		for i in range(i0, i1):
			var ta: float = float(i) / last
			var tb: float = float(i + 1) / last
			var p0 := _spin(outer[i], seam.call(ta))
			var p1 := _spin(outer[i + 1], seam.call(tb))
			var p2 := _spin(inner[i + 1], seam.call(tb))
			var p3 := _spin(inner[i], seam.call(ta))
			var normal := (p1 - p0).cross(p3 - p0).normalized()
			if side == 0:
				normal = -normal
			_flat_quad(st, p0, p1, p2, p3, normal)
	# The top of the row and, for a row that does not start at the base, its bottom: annular cut faces.
	for edge in 2:
		var i := i1 if edge == 0 else i0
		if edge == 1 and i0 == 0:
			continue
		var t: float = float(i) / last
		for d in divisions:
			var f0 := float(d) / divisions
			var f1 := float(d + 1) / divisions
			var a0 := lerpf(seam_a.call(t), seam_b.call(t), f0)
			var a1 := lerpf(seam_a.call(t), seam_b.call(t), f1)
			var p0 := _spin(outer[i], a0)
			var p1 := _spin(outer[i], a1)
			var p2 := _spin(inner[i], a1)
			var p3 := _spin(inner[i], a0)
			var normal := Vector3.UP if edge == 0 else Vector3.DOWN
			_flat_quad(st, p0, p3, p2, p1, normal)
	for i in range(i0, i1 + 1):
		var t: float = float(i) / last
		for f in [0.0, 0.5, 1.0]:
			var a: float = lerpf(seam_a.call(t), seam_b.call(t), f)
			points.append(_spin(outer[i], a))
			points.append(_spin(inner[i], a))
	return {"mesh": st.commit(), "points": points}


static func _spin(p: Vector2, angle: float) -> Vector3:
	return Vector3(p.x * cos(angle), p.y, p.x * sin(angle))


static func _arc_lengths(profile: PackedVector2Array) -> PackedFloat32Array:
	var lengths := PackedFloat32Array([0.0])
	for i in range(1, profile.size()):
		lengths.append(lengths[i - 1] + profile[i].distance_to(profile[i - 1]))
	return lengths


## A vertex of a turned surface. `shade` goes into the vertex colour: 0 outside, 1 inside, 0.5 on a cut.
static func _vertex(profile: PackedVector2Array, normals: PackedVector2Array, along: PackedFloat32Array,
		i: int, angle: float, full: float, shade: float, flip := false) -> Dictionary:
	var n := normals[i] * (-1.0 if flip else 1.0)
	return {
		"position": _spin(profile[i], angle),
		"normal": Vector3(n.x * cos(angle), n.y, n.x * sin(angle)),
		"uv": Vector2(angle / full, along[i]),
		"shade": shade,
	}


static func _quad(st: SurfaceTool, a: Dictionary, b: Dictionary, c: Dictionary, d: Dictionary) -> void:
	var order := [a, b, c, a, c, d]
	# Godot draws the clockwise side of a triangle: flip the order when the winding faces against the normals.
	var winding := (b["position"] - a["position"]).cross(c["position"] - a["position"]) as Vector3
	if winding.dot(a["normal"] as Vector3) > 0.0:
		order = [a, c, b, a, d, c]
	for v: Dictionary in order:
		st.set_normal(v["normal"])
		st.set_uv(v["uv"])
		st.set_color(Color(v["shade"], 0.0, 0.0))
		st.add_vertex(v["position"])


static func _flat_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
	var order := [a, b, c, a, c, d]
	if (b - a).cross(c - a).dot(normal) > 0.0:
		order = [a, c, b, a, d, c]
	for v: Vector3 in order:
		st.set_normal(normal)
		st.set_color(Color(0.5, 0.0, 0.0))
		st.set_uv(Vector2(v.x, v.z))
		st.add_vertex(v)
