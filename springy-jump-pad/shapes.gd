class_name Shapes
extends RefCounted
## Smooth meshes built in code: a box with rounded edges and a flat disc of concentric rings.
## Both carry smooth normals, so nothing shows a facet.


## A box centred on the origin with its edges and corners rounded. UV runs 0 to 1 across each
## face, and COLOR.r says which face (0 to 5: +x, -x, +y, -y, +z, -z) for the shaders.
static func rounded_box(size: Vector3, radius: float, steps := 7) -> ArrayMesh:
	var half := size * 0.5
	radius = minf(radius, minf(half.x, minf(half.y, half.z)) * 0.999)
	var inner := half - Vector3.ONE * radius
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	var faces := [
		[Vector3.RIGHT, Vector3.BACK, Vector3.UP],
		[Vector3.LEFT, Vector3.FORWARD, Vector3.UP],
		[Vector3.UP, Vector3.RIGHT, Vector3.FORWARD],
		[Vector3.DOWN, Vector3.RIGHT, Vector3.BACK],
		[Vector3.BACK, Vector3.LEFT, Vector3.UP],
		[Vector3.FORWARD, Vector3.RIGHT, Vector3.UP],
	]
	for face_index in 6:
		var face: Array = faces[face_index]
		var n: Vector3 = face[0]
		var u: Vector3 = face[1]
		var v: Vector3 = face[2]
		var us := _samples(absf(u.dot(half)), absf(u.dot(inner)), steps)
		var vs := _samples(absf(v.dot(half)), absf(v.dot(inner)), steps)
		var base := vertices.size()
		for b in vs.size():
			for a in us.size():
				var q: Vector3 = n * absf(n.dot(half)) + u * us[a] + v * vs[b]
				var p := q.clamp(-inner, inner)
				var normal := (q - p).normalized()
				vertices.append(p + normal * radius)
				normals.append(normal)
				uvs.append(Vector2(us[a] / absf(u.dot(half)) * 0.5 + 0.5, 0.5 - vs[b] / absf(v.dot(half)) * 0.5))
				colours.append(Color(float(face_index) / 5.0, 0.0, 0.0))
		var row := us.size()
		for b in vs.size() - 1:
			for a in us.size() - 1:
				var i0 := base + b * row + a
				indices.append_array([i0, i0 + 1, i0 + row, i0 + 1, i0 + row + 1, i0 + row])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_wind_outward(mesh)
	return mesh


## Sample positions along one face axis: dense across each rounded edge, one span across the flat.
static func _samples(half: float, inner: float, steps: int) -> Array[float]:
	var out: Array[float] = []
	for i in steps:
		out.append(-half + (half - inner) * float(i) / float(steps))
	out.append(-inner)
	out.append(inner)
	for i in range(1, steps + 1):
		out.append(inner + (half - inner) * float(i) / float(steps))
	return out


## Make every triangle face the way its normals point (Godot's front face is clockwise).
static func _wind_outward(mesh: ArrayMesh) -> void:
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for t in range(0, indices.size(), 3):
		var a := indices[t]
		var b := indices[t + 1]
		var c := indices[t + 2]
		var face := (vertices[b] - vertices[a]).cross(vertices[c] - vertices[a])
		if face.dot(normals[a] + normals[b] + normals[c]) > 0.0:
			indices[t + 1] = c
			indices[t + 2] = b
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


## A flat disc facing up, in concentric rings, so a shader can bend it. UV is the plan view.
static func disc(radius: float, rings := 28, segments := 72) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	vertices.append(Vector3.ZERO)
	normals.append(Vector3.UP)
	uvs.append(Vector2(0.5, 0.5))
	for r in range(1, rings + 1):
		var f := float(r) / float(rings)
		for s in segments:
			var a := float(s) / float(segments) * TAU
			vertices.append(Vector3(cos(a) * f * radius, 0.0, sin(a) * f * radius))
			normals.append(Vector3.UP)
			uvs.append(Vector2(0.5 + cos(a) * f * 0.5, 0.5 + sin(a) * f * 0.5))
	for s in segments:
		indices.append_array([0, 1 + s, 1 + (s + 1) % segments])
	for r in range(1, rings):
		var a0 := 1 + (r - 1) * segments
		var a1 := 1 + r * segments
		for s in segments:
			var s1 := (s + 1) % segments
			indices.append_array([a0 + s, a1 + s, a0 + s1, a0 + s1, a1 + s, a1 + s1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
