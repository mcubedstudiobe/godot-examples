class_name LeafMesh
extends RefCounted
## A giant fallen leaf you can stand on, as a mesh: an outline that is blunt at the stem and pointed at the tip, a top that dips
## toward its edges and its tip, and an underside a little lower, with a thin wall round the rim. UV.x runs along the leaf
## (0 at the stem, 1 at the tip) and UV.y across it (-1 to 1 on the two edges). The top surface is at height 0 on the midrib
## where the plush stands, so a collision box with its top at the same height is exactly the floor.

const COLUMNS := 36
const ROWS := 10


## `length` along x, `width` across z, `thickness` the leaf's depth at the midrib, `droop` how far the edges dip below the rib.
static func build(length: float, width: float, thickness: float, droop: float) -> ArrayMesh:
	var top := PackedVector3Array()
	var top_n := PackedVector3Array()
	var top_uv := PackedVector2Array()
	var under := PackedVector3Array()
	var under_n := PackedVector3Array()
	var under_uv := PackedVector2Array()
	for i in COLUMNS + 1:
		var u := float(i) / COLUMNS
		for j in 2 * ROWS + 1:
			var v := float(j - ROWS) / ROWS
			var half := _half_width(u) * width * 0.5
			var x := u * length
			var z := v * half
			var y := _height(u, v, droop)
			top.append(Vector3(x, y, z))
			top_uv.append(Vector2(u, v))
			var eps := 0.01
			var dx := (_height(minf(u + eps, 1.0), v, droop) - _height(maxf(u - eps, 0.0), v, droop)) / (2.0 * eps * length)
			var dz := (_height(u, minf(v + eps, 1.0), droop) - _height(u, maxf(v - eps, -1.0), droop)) / (2.0 * eps * maxf(half, 0.05))
			top_n.append(Vector3(-dx, 1.0, -dz).normalized())
			var rim := 1.0 - 0.7 * absf(v)
			under.append(Vector3(x, y - thickness * rim * (0.35 + 0.65 * sin(PI * u)), z))
			under_n.append(Vector3(0.0, -1.0, 0.0))
			under_uv.append(Vector2(u, v))
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var stride := 2 * ROWS + 1
	for i in COLUMNS:
		for j in 2 * ROWS:
			var a := i * stride + j
			var b := a + 1
			var c := a + stride
			var d := c + 1
			# The top, wound so it faces up.
			for k: int in [a, c, b, b, c, d]:
				verts.append(top[k])
				normals.append(top_n[k])
				uvs.append(top_uv[k])
			# The underside faces down.
			for k: int in [a, b, c, b, d, c]:
				verts.append(under[k])
				normals.append(under_n[k])
				uvs.append(under_uv[k])
	# The wall round the two long edges.
	for i in COLUMNS:
		for edge: int in [0, 2 * ROWS]:
			var a := i * stride + edge
			var c := a + stride
			var outward := -1.0 if edge == 0 else 1.0
			var n := Vector3(0.0, 0.0, outward)
			var quad := [top[a], top[c], under[a], under[c]]
			var q_uv := [top_uv[a], top_uv[c], under_uv[a], under_uv[c]]
			var idx: Array = [0, 2, 1, 1, 2, 3] if edge == 0 else [0, 1, 2, 1, 3, 2]
			for k: int in idx:
				verts.append(quad[k])
				normals.append(n)
				uvs.append(q_uv[k])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## The outline: how wide the leaf is (0 to 1 of the full width) a share `u` of the way along it.
static func _half_width(u: float) -> float:
	return pow(sin(PI * pow(u, 0.7)), 0.85)


## The surface's height at (u, v): the midrib is a touch raised, the edges and the tip dip.
static func _height(u: float, v: float, droop: float) -> float:
	return 0.018 * (1.0 - absf(v)) * sin(PI * u) - droop * v * v * (0.4 + 0.6 * u) - droop * 0.9 * pow(u, 4.0)
