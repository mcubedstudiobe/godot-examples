class_name Shapes
extends RefCounted
## Smooth, rounded lumps: the rocks, the chips that fly off them and the gold nugget are all one icosphere pushed about by
## noise, squared up a little for a chunky body, and shaded smooth. None of them has a flat face or a hard corner.


## A lump. `size` is its half extents in metres, `rough` how far the noise pushes the surface (0.15 is a boulder),
## `chunk` how far it is squared towards a block (0 is a ball, 0.4 a chunky rounded block), `flat_base` how much of its
## underside is pressed flat so it sits on the floor (0 keeps it round). Its lowest point sits on y = 0.
static func lump(detail: int, seed: int, size: Vector3, rough := 0.15, chunk := 0.3, flat_base := 0.0) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.frequency = 1.0
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	var verts := PackedVector3Array()
	var tris := PackedInt32Array()
	_icosphere(detail, verts, tris)
	var low := 1.0e9
	for i in verts.size():
		var n := verts[i].normalized()
		var bump := noise.get_noise_3dv(n * 1.25) * 1.2 + noise.get_noise_3dv(n * 2.9 + Vector3(7.1, 3.3, 1.7)) * 0.28
		# Squaring: pull the sphere out towards the corners of a cube, then round it again with a power mean.
		var a := n.abs()
		var p := 4.0
		var squared := n / pow(pow(a.x, p) + pow(a.y, p) + pow(a.z, p), 1.0 / p)
		var shaped := n.lerp(squared, chunk)
		var v := shaped * (1.0 + rough * bump) * size
		if flat_base > 0.0 and v.y < -size.y * (1.0 - flat_base):
			var floor_y := -size.y * (1.0 - flat_base)
			v.y = floor_y + (v.y - floor_y) * 0.12
		verts[i] = v
		low = minf(low, v.y)
	for i in verts.size():
		verts[i].y -= low
	return _smooth_mesh(verts, tris)


## An icosphere of unit radius: 20 triangles, each split into four `detail` times, with the new corners shared.
static func _icosphere(detail: int, verts: PackedVector3Array, tris: PackedInt32Array) -> void:
	var t := (1.0 + sqrt(5.0)) * 0.5
	for p in [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t),
			Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]:
		verts.append((p as Vector3).normalized())
	tris.append_array(PackedInt32Array([0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
			3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]))
	for level in detail:
		var cache := {}
		var next := PackedInt32Array()
		for i in range(0, tris.size(), 3):
			var m: Array[int] = []
			for e in 3:
				var a := tris[i + e]
				var b := tris[i + (e + 1) % 3]
				var key := mini(a, b) * 100000 + maxi(a, b)
				if not cache.has(key):
					cache[key] = verts.size()
					verts.append(((verts[a] + verts[b]) * 0.5).normalized())
				m.append(cache[key])
			next.append_array(PackedInt32Array([tris[i], m[0], m[2], tris[i + 1], m[1], m[0], tris[i + 2], m[2], m[1], m[0], m[1], m[2]]))
		tris.clear()
		tris.append_array(next)


## The mesh with one normal per shared corner: the average of the faces that meet there, so it shades round.
static func _smooth_mesh(verts: PackedVector3Array, tris: PackedInt32Array) -> ArrayMesh:
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	for i in range(0, tris.size(), 3):
		var a := verts[tris[i]]
		var b := verts[tris[i + 1]]
		var c := verts[tris[i + 2]]
		var face := (b - a).cross(c - a)
		for e in 3:
			normals[tris[i + e]] += face
	for i in normals.size():
		normals[i] = normals[i].normalized()
	# The triangles above run anticlockwise seen from outside; Godot's front faces run clockwise.
	var front := PackedInt32Array()
	front.resize(tris.size())
	for i in range(0, tris.size(), 3):
		front[i] = tris[i]
		front[i + 1] = tris[i + 2]
		front[i + 2] = tris[i + 1]
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = front
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
