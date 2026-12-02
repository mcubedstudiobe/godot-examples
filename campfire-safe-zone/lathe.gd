class_name Lathe
extends RefCounted
## Turns a profile into a mesh by spinning it around the Y axis. The profile is a list of
## (radius, height) points that runs from the bottom of the axis, up the outside, to the top of the
## axis. Smooth shading gives a round shape; flat shading gives facets, like a cut gem.


static func mesh(profile: PackedVector2Array, segments: int, smooth: bool = true) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var count := profile.size()
	# The outward normal of each profile segment, and a blend of the two at each point.
	var seg_normals: Array[Vector2] = []
	for i in count - 1:
		var d := profile[i + 1] - profile[i]
		seg_normals.append(Vector2(d.y, -d.x).normalized())
	for i in count - 1:
		var n0 := seg_normals[i]
		var n1 := seg_normals[i]
		if smooth:
			n0 = (seg_normals[i - 1] + seg_normals[i]).normalized() if i > 0 else seg_normals[i]
			n1 = (seg_normals[i] + seg_normals[i + 1]).normalized() if i < count - 2 else seg_normals[i]
		for k in segments:
			var a0 := TAU * k / segments
			var a1 := TAU * (k + 1) / segments
			var quad: Array[Vector3] = []
			var quad_n: Array[Vector3] = []
			var quad_uv: Array[Vector2] = []
			for corner in 4:
				var row := i + (corner >> 1)
				var a := a0 if (corner & 1) == 0 else a1
				var r := profile[row].x
				quad.append(Vector3(r * cos(a), profile[row].y, r * sin(a)))
				var sn := n0 if (corner >> 1) == 0 else n1
				if not smooth:
					# One normal for the whole face, turned to the middle of its angle.
					var am := (a0 + a1) * 0.5
					quad_n.append(Vector3(sn.x * cos(am), sn.y, sn.x * sin(am)).normalized())
				else:
					quad_n.append(Vector3(sn.x * cos(a), sn.y, sn.x * sin(a)).normalized())
				quad_uv.append(Vector2(a / TAU, float(row) / (count - 1)))
			# Two triangles, wound clockwise as seen from outside.
			for tri in [[0, 2, 3], [0, 3, 1]]:
				var t: Array = tri
				var geo := (quad[t[1]] - quad[t[0]]).cross(quad[t[2]] - quad[t[0]])
				var mid := (quad_n[t[0]] + quad_n[t[1]] + quad_n[t[2]])
				if geo.dot(mid) > 0.0:
					t = [t[0], t[2], t[1]]
				for v: int in t:
					verts.append(quad[v])
					normals.append(quad_n[v])
					uvs.append(quad_uv[v])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


## Sweeps a round profile along a path: `points` are the centre line and `radii` the tube's radius at each one. Smooth shading,
## closed round the tube, open at the two ends (a bow limb ends in a rounded cap that the caller adds).
static func tube(points: PackedVector3Array, radii: PackedFloat32Array, sides: int) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var count := points.size()
	var side := Vector3.RIGHT
	var previous_dir := Vector3.ZERO
	for i in count:
		var dir := (points[mini(i + 1, count - 1)] - points[maxi(i - 1, 0)]).normalized()
		# Carry the same side vector along the path (parallel transport), so the ring never twists.
		if i == 0:
			side = dir.cross(Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT).normalized()
		else:
			var axis := previous_dir.cross(dir)
			if axis.length() > 0.00001:
				side = side.rotated(axis.normalized(), previous_dir.angle_to(dir))
		previous_dir = dir
		var up := dir.cross(side).normalized()
		for k in sides + 1:
			var a := TAU * float(k) / float(sides)
			var n := side * cos(a) + up * sin(a)
			verts.append(points[i] + n * radii[i])
			normals.append(n)
			uvs.append(Vector2(float(k) / float(sides), float(i) / float(count - 1)))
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
