class_name Course
extends RefCounted
## The course along the forest floor, side-on: the floor itself at y = 0, three giant fallen leaves to stand on, a mossy log at
## the end, and where each enemy walks. Every entry is where something stands and how high its top is; the same numbers build
## its collision box and place its model. Everything is a flat box with its top at the surface to land on.

const FLOOR_X0 := -14.0
const FLOOR_X1 := 44.0
## The course is this deep, front to back, and the plush walks down the middle.
const DEPTH := 1.6
const THICKNESS := 0.4

## The giant leaves: a name, where the leaf's stem and tip are along x, how high its top is, how wide it is front to back, and
## whether it points left (-1) or right (1). The leaf lies on a few acorns, so its underside is open.
const LEAVES := [
	{"name": &"leaf_one", "x0": 2.3, "x1": 6.0, "top": 0.3, "width": 2.0, "dir": 1.0, "seed": 0.11},
	{"name": &"leaf_two", "x0": 24.0, "x1": 27.2, "top": 0.34, "width": 1.9, "dir": -1.0, "seed": 0.47},
	{"name": &"leaf_three", "x0": 29.4, "x1": 33.6, "top": 0.46, "width": 2.1, "dir": 1.0, "seed": 0.83},
]

## The mossy log: its left and right end, and the height of its top.
const LOG := {"x0": 35.6, "x1": 39.8, "top": 0.7}

## The enemies: where each one stands (on the floor, or on a leaf's top), how far it walks either way, which way it starts
## and what colour its plush is dyed. Walking is slow and short, so a stomp is easy to line up.
const FOES := [
	{"x": 4.4, "y": 0.3, "range": 0.4, "dir": 1.0, "dye": "#8f4fa8"},     # on the first leaf: the plain stomp
	{"x": 8.6, "y": 0.0, "range": 0.35, "dir": -1.0, "dye": "#2f9c8e"},   # the open floor: a stomp from above
	{"x": 11.0, "y": 0.0, "range": 0.4, "dir": -1.0, "dye": "#c8683a"},   # the open floor: the side touch
	{"x": 14.4, "y": 0.0, "range": 0.3, "dir": 1.0, "dye": "#8f4fa8"},    # the chain: seven in a row, close together
	{"x": 15.95, "y": 0.0, "range": 0.3, "dir": -1.0, "dye": "#2f9c8e"},
	{"x": 17.5, "y": 0.0, "range": 0.3, "dir": 1.0, "dye": "#c8683a"},
	{"x": 19.05, "y": 0.0, "range": 0.3, "dir": -1.0, "dye": "#8f4fa8"},
	{"x": 20.6, "y": 0.0, "range": 0.3, "dir": 1.0, "dye": "#2f9c8e"},
	{"x": 22.15, "y": 0.0, "range": 0.3, "dir": -1.0, "dye": "#c8683a"},
	{"x": 23.7, "y": 0.0, "range": 0.25, "dir": 1.0, "dye": "#8f4fa8"},
]

## Where the plush starts for each spot the tutorial picks (Tab cycles them).
const STARTS := {
	&"hook": Vector3(2.7, 0.3, 0.0),
	&"open": Vector3(6.6, 0.0, 0.0),
	&"chain": Vector3(12.4, 0.0, 0.0),
}
const START_ORDER := [&"hook", &"open", &"chain"]


## Static collision for the floor, every leaf and the log, as flat boxes whose tops are the surfaces to land on.
static func build_colliders(parent: Node3D) -> void:
	parent.add_child(_box(Vector3(FLOOR_X1 - FLOOR_X0, THICKNESS, DEPTH * 2.0), Vector3((FLOOR_X0 + FLOOR_X1) * 0.5, -THICKNESS * 0.5, 0.0)))
	for spec: Dictionary in LEAVES:
		var x0: float = spec["x0"]
		var x1: float = spec["x1"]
		var top: float = spec["top"]
		# The leaf is pointed at its tip and blunt at its stem: only the broad middle two thirds is flat enough to stand on.
		var near := x0 + (x1 - x0) * 0.08 if float(spec["dir"]) > 0.0 else x0 + (x1 - x0) * 0.2
		var far := x1 - (x1 - x0) * 0.2 if float(spec["dir"]) > 0.0 else x1 - (x1 - x0) * 0.08
		parent.add_child(_box(Vector3(far - near, top + 0.2, 1.3), Vector3((near + far) * 0.5, (top - 0.2) * 0.5, 0.0)))
	var log_top: float = LOG["top"]
	var log_x0: float = LOG["x0"]
	var log_x1: float = LOG["x1"]
	parent.add_child(_box(Vector3(log_x1 - log_x0, log_top + 0.2, 1.2), Vector3((log_x0 + log_x1) * 0.5, (log_top - 0.2) * 0.5, 0.0)))


static func _box(size: Vector3, centre: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = Hero.LAYER_WORLD
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = centre
	return body
