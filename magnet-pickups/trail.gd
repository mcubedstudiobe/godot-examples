class_name Trail
extends RefCounted
## The winding path and every pickup lying on it. The path is a smooth curve through a few points;
## a pickup sits `along` metres down the path and `across` metres to its right. Everything is fixed
## numbers, so every run is the same run.

## The path's control points, as (x, z) in metres.
const POINTS: Array[Vector2] = [
	Vector2(0.0, -6.0), Vector2(0.0, 4.0), Vector2(3.5, 14.0), Vector2(-1.5, 25.0),
	Vector2(-5.5, 36.0), Vector2(-1.0, 47.0), Vector2(5.5, 57.0), Vector2(4.5, 69.0),
	Vector2(-1.5, 79.0), Vector2(-5.0, 90.0), Vector2(-1.5, 101.0), Vector2(3.5, 112.0),
	Vector2(3.0, 124.0), Vector2(0.0, 136.0),
]
## Half the width of the walked path.
const HALF_WIDTH := 1.5
## Where the run starts, and how high a pickup hovers over the ground.
const START := 0.0
const HOVER := 0.55

## Clusters of pickups: where each starts, how many, the gap between them, and how far they weave. Pickups
## lie on the path's far side from the camera, so none ever passes between the lens and the plush.
## Close pickups make a streak; the long gaps between clusters end it.
const CLUSTERS: Array[Dictionary] = [
	# A first handful, for the plain pickup.
	{"along": 8.0, "count": 5, "step": 1.2, "weave": 0.3, "gems": []},
	# A run for the finished feel: greed, the puff and the climbing notes all at once.
	{"along": 22.0, "count": 8, "step": 1.0, "weave": 0.9, "gems": [3]},
	# The magnet.
	{"along": 46.3, "count": 8, "step": 1.0, "weave": 0.9, "gems": []},
	# The flying copy, with two gems.
	{"along": 63.5, "count": 7, "step": 1.0, "weave": 0.95, "gems": [2, 5]},
	# The rising scale: a run of eight, a gap long enough to reset the streak, a second run, another gap, a restart.
	{"along": 78.5, "count": 8, "step": 1.0, "weave": 0.9, "gems": []},
	{"along": 93.4, "count": 6, "step": 1.0, "weave": 0.9, "gems": [3]},
	{"along": 102.2, "count": 3, "step": 1.0, "weave": 0.6, "gems": []},
	# The finished feel, ending just before the last coin comes into sight.
	{"along": 110.0, "count": 9, "step": 1.0, "weave": 0.95, "gems": [2, 6]},
]
## The last coin lies off the path, on its left (away from the camera), in a ring of mushrooms on its far side.
const LAST_ALONG := 125.8
const LAST_ACROSS := -3.4

static var curve: Curve3D


static func get_curve() -> Curve3D:
	if curve != null:
		return curve
	curve = Curve3D.new()
	curve.bake_interval = 0.1
	var n := POINTS.size()
	for i in n:
		var p := POINTS[i]
		var before := POINTS[maxi(i - 1, 0)]
		var after := POINTS[mini(i + 1, n - 1)]
		var handle := (after - before) / 6.0
		curve.add_point(Vector3(p.x, 0.0, p.y), Vector3(-handle.x, 0.0, -handle.y), Vector3(handle.x, 0.0, handle.y))
	return curve


static func length() -> float:
	return get_curve().get_baked_length()


## The point on the path `along` metres from its start.
static func point(along: float) -> Vector3:
	return get_curve().sample_baked(clampf(along, 0.0, length()))


## The way the path runs there, flat and unit length.
static func heading(along: float) -> Vector3:
	var a := point(along - 0.4)
	var b := point(along + 0.4)
	var d := b - a
	d.y = 0.0
	return d.normalized()


## The path's right-hand side there (the plush's right when it runs down the path).
static func right(along: float) -> Vector3:
	return heading(along).cross(Vector3.UP)


## A place `across` metres to the right of the path at `along` metres.
static func place(along: float, across: float) -> Vector3:
	return point(along) + right(along) * across


## Every pickup: {along, across, gem (-1 for a coin, else a gem colour), last}.
static func layout() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cluster in CLUSTERS:
		for i in int(cluster["count"]):
			var gems: Array = cluster["gems"]
			out.append({
				"along": float(cluster["along"]) + i * float(cluster["step"]),
				"across": float(cluster["weave"]) * (0.5 * sin(i * 1.15 + float(cluster["along"])) - 0.45),
				"gem": (gems.find(i) % 3) if gems.has(i) else -1,
				"last": false,
			})
	out.append({"along": LAST_ALONG, "across": LAST_ACROSS, "gem": -1, "last": true})
	return out
