class_name Breakables
extends RefCounted
## The parts a crate and a clay pot are cut into. The whole prop and the pre-cut copy are built from the very
## same parts, so the pieces are the prop cut apart: the same material, with the seams where the parts meet.
## Parts are in the prop's own space: the origin on the floor under its centre, +Y up.

enum Kind { CRATE, POT }

const WOOD := preload("res://wood.gdshader")
const CLAY := preload("res://clay.gdshader")

## The crate: a cube this wide, with a post at each corner, three slats on each side, a lid and a base.
const CRATE_EDGE := 0.56
const POST := 0.06
const SLAT_THICK := 0.028
const SLAT_HEIGHT := 0.15
const SLAT_GAP := 0.025
const PLATE_THICK := 0.03
## The pot: its rows of shards and how many shards make a row.
const POT_PROFILE_OUTER := [
	[0.0, 0.0], [0.1, 0.0], [0.15, 0.008], [0.19, 0.05], [0.222, 0.13], [0.24, 0.22], [0.238, 0.3],
	[0.215, 0.37], [0.17, 0.425], [0.155, 0.46], [0.16, 0.49], [0.182, 0.51], [0.19, 0.52],
]
const POT_WALL := 0.02
const POT_SHARD_ROWS := [[0, 6], [6, 12]]
const POT_SHARDS_PER_ROW := 6

static var _pot_cache: Array[Dictionary] = []


static func wood_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = WOOD
	return material


static func clay_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = CLAY
	return material


## Every part of a crate: its size, where it sits and the way its grain runs.
static func crate_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	var half := CRATE_EDGE * 0.5
	var inner := CRATE_EDGE - 2.0 * POST
	var post_height := CRATE_EDGE - 2.0 * PLATE_THICK
	var post_at := half - POST * 0.5
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			parts.append(_part("post", Vector3(POST, post_height, POST), Vector3(sx * post_at, half, sz * post_at), Vector3.UP))
	var slat_at := half - SLAT_THICK * 0.5
	for row in 3:
		var y := PLATE_THICK + SLAT_HEIGHT * 0.5 + float(row) * (SLAT_HEIGHT + SLAT_GAP)
		for side in [-1.0, 1.0]:
			parts.append(_part("slat", Vector3(inner, SLAT_HEIGHT, SLAT_THICK), Vector3(0.0, y, side * slat_at), Vector3.RIGHT))
			parts.append(_part("slat", Vector3(SLAT_THICK, SLAT_HEIGHT, inner), Vector3(side * slat_at, y, 0.0), Vector3.BACK))
	for k in 3:
		var width := CRATE_EDGE / 3.0 - 0.008
		var x := (float(k) - 1.0) * CRATE_EDGE / 3.0
		parts.append(_part("lid", Vector3(width, PLATE_THICK, CRATE_EDGE), Vector3(x, CRATE_EDGE - PLATE_THICK * 0.5, 0.0), Vector3.BACK))
	for k in 2:
		var x := (float(k) - 0.5) * CRATE_EDGE * 0.5
		parts.append(_part("base", Vector3(CRATE_EDGE * 0.5 - 0.008, PLATE_THICK, CRATE_EDGE), Vector3(x, PLATE_THICK * 0.5, 0.0), Vector3.BACK))
	return parts


static func _part(kind: String, size: Vector3, at: Vector3, along: Vector3) -> Dictionary:
	return {"kind": kind, "size": size, "at": at, "along": along, "volume": size.x * size.y * size.z}


## The pot's shards: each a mesh cut from the same turned shell and the points of its collision shape. The
## seams between two neighbours use the same seam angles, so the shards fit exactly. The upper row's seams sit
## half a shard round from the lower row's.
static func pot_parts() -> Array[Dictionary]:
	if not _pot_cache.is_empty():
		return _pot_cache
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for p in POT_PROFILE_OUTER:
		outer.append(Vector2(p[0], p[1]))
	var normals := Lathe.profile_normals(outer)
	for i in outer.size():
		inner.append(_inner_point(outer[i], normals[i], i, outer.size()))
	for r in POT_SHARD_ROWS.size():
		var rows: Array = POT_SHARD_ROWS[r]
		for k in POT_SHARDS_PER_ROW:
			var offset := TAU / POT_SHARDS_PER_ROW * (0.5 if r == 1 else 0.0)
			var a := _seam(k, offset, r)
			var b := _seam(k + 1, offset, r)
			var sector := Lathe.shell_sector(outer, inner, rows[0], rows[1], a, b, 5)
			var points: PackedVector3Array = sector["points"]
			var centre := Vector3.ZERO
			for p in points:
				centre += p
			centre /= points.size()
			_pot_cache.append({
				"kind": "shard", "mesh": sector["mesh"], "points": points, "at": centre,
				"volume": 0.0006 * (1.5 if rows[0] == 0 else 1.0),
			})
	return _pot_cache


## The inner wall: the outer profile moved in along its normal by the wall's thickness (kept above the floor).
static func _inner_point(p: Vector2, normal: Vector2, i: int, count: int) -> Vector2:
	var moved := p - normal * POT_WALL
	if i == count - 1:
		moved = Vector2(p.x - POT_WALL, p.y)
	return Vector2(maxf(moved.x, 0.0), maxf(moved.y, POT_WALL))


## The angle of seam k as a function of height, wobbling a little so a crack runs like a crack.
static func _seam(k: int, offset: float, row: int) -> Callable:
	var base := TAU / POT_SHARDS_PER_ROW * float(k) + offset
	return func(t: float) -> float:
		return base + 0.1 * sin(t * 11.0 + float(k % POT_SHARDS_PER_ROW) * 2.3 + float(row) * 1.1)
