class_name Lathe
extends RefCounted
## Round things turned on a lathe: a profile of (radius, height) points spun about the vertical axis, with
## smooth normals taken from the profile, so a glove or a head guard has no facets.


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
