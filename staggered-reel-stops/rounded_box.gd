class_name RoundedBox
extends RefCounted
## A box with rounded edges and corners, as one smooth mesh. Every vertex of a subdivided cube is pushed out to the same distance
## from the nearest point of a smaller inner box, which rounds the edges and leaves the faces flat.


static func mesh(size: Vector3, radius: float, divisions := 8) -> ArrayMesh:
	var half := size * 0.5
	var inner := half - Vector3.ONE * radius
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	# Six faces of a unit cube, each a grid of (divisions + 1)^2 points.
	var axes := [
		[Vector3.RIGHT, Vector3.UP, Vector3.BACK],
		[Vector3.LEFT, Vector3.UP, Vector3.FORWARD],
		[Vector3.FORWARD, Vector3.UP, Vector3.RIGHT],
		[Vector3.BACK, Vector3.UP, Vector3.LEFT],
		[Vector3.UP, Vector3.BACK, Vector3.LEFT],
		[Vector3.DOWN, Vector3.FORWARD, Vector3.LEFT],
	]
	var side := divisions + 1
	for face in axes:
		var normal: Vector3 = face[0]
		var up: Vector3 = face[1]
		var across: Vector3 = face[2]
		var base := verts.size()
		for j in side:
			for i in side:
				var u := float(i) / divisions * 2.0 - 1.0
				var v := float(j) / divisions * 2.0 - 1.0
				var on_cube := normal + across * u + up * v
				# Bunch the grid toward the edges, where the rounding is, by easing the coordinate.
				var shaped := Vector3(_ease(on_cube.x), _ease(on_cube.y), _ease(on_cube.z))
				var point := shaped * half
				var core := point.clamp(-inner, inner)
				var n := (point - core).normalized()
				if n == Vector3.ZERO:
					n = normal
				verts.append(core + n * radius)
				normals.append(n)
				uvs.append(Vector2(float(i) / divisions, float(j) / divisions))
		for j in divisions:
			for i in divisions:
				var a := base + j * side + i
				var b := a + 1
				var c := a + side
				var d := c + 1
				var flip := (across.cross(up)).dot(normal) < 0.0
				if flip:
					indices.append_array([a, b, c, b, d, c])
				else:
					indices.append_array([a, c, b, b, c, d])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


## Spreads the grid's points toward the corners so the curved part of each edge gets most of them.
static func _ease(x: float) -> float:
	return signf(x) * (1.0 - pow(1.0 - minf(absf(x), 1.0), 1.6)) if absf(x) < 1.0 else signf(x)
