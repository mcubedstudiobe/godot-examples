class_name Course
extends RefCounted
## The course along the desk: toy blocks, a drum, a stack of books and a rubber duck. Each entry
## is where one prop stands and how high its top is; the same numbers build its collision box
## and place its model. The desk itself is the floor, with its top at y = 0.

## The desk's top surface spans this far along x.
const DESK_X0 := -9.0
const DESK_X1 := 24.0
## Props and the desk are this deep, front to back, and the plush walks down the middle.
const DEPTH := 1.6
const PLATFORM_THICKNESS := 0.3

## Name, kind, left and right edge of the top, and the top's height above the desk.
const PROPS := [
	{"name": &"block_a", "kind": &"block", "x0": 2.5, "x1": 3.9, "top": 0.55, "colour": 0},
	{"name": &"block_b", "kind": &"block", "x0": 4.8, "x1": 5.9, "top": 0.95, "colour": 1},
	{"name": &"drum", "kind": &"drum", "x0": 7.1, "x1": 9.5, "top": 0.85},
	{"name": &"books", "kind": &"books", "x0": 11.2, "x1": 13.2, "top": 0.9},
	{"name": &"duck", "kind": &"duck", "x0": 15.5, "x1": 16.7, "top": 1.0},
]

## Where to stand for each start (the middle of a prop's top, or the desk).
const STARTS := {
	&"desk": Vector3(-0.6, 0.0, 0.0),
	&"block_a": Vector3(3.2, 0.55, 0.0),
	&"block_b": Vector3(5.35, 0.95, 0.0),
	&"drum": Vector3(8.3, 0.85, 0.0),
	&"books": Vector3(12.3, 0.9, 0.0),
}


## Static collision for the desk and every prop, as flat boxes whose tops are the surfaces to land
## on. A body's `prop` meta names the prop (the plush reads it on landing).
static func build_colliders(parent: Node3D, nodes: Dictionary) -> void:
	var desk := _box(Vector3(DESK_X1 - DESK_X0, PLATFORM_THICKNESS, DEPTH * 2.0), Vector3((DESK_X0 + DESK_X1) * 0.5, -PLATFORM_THICKNESS * 0.5, 0.0))
	desk.set_meta(&"prop", nodes.get(&"desk"))
	parent.add_child(desk)
	for spec: Dictionary in PROPS:
		var top: float = spec["top"]
		var width: float = float(spec["x1"]) - float(spec["x0"])
		var body := _box(Vector3(width, top + 0.2, DEPTH), Vector3((float(spec["x0"]) + float(spec["x1"])) * 0.5, (top - 0.2) * 0.5, 0.0))
		body.name = spec["name"]
		body.set_meta(&"prop", nodes.get(spec["name"]))
		parent.add_child(body)


static func _box(size: Vector3, centre: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = centre
	return body

## The scripted run: tick, then what happens. "right" starts running right, "press" and "release"
## hold and let go of the jump button, "stop" stops running.
const RUN := [
	[0, "right"],
	[18, "press"], [21, "release"], # up onto the first block
	[54, "press"], [57, "release"], # onto the second
	[88, "stop"],
	[95, "right"],
	[107, "press"], [110, "release"], # the drum
	[157, "press"], [161, "release"], # the books
	[202, "press"], [205, "release"], # off the books
	[220, "press"], [223, "release"], # and the second jump in the air, onto the duck
	[240, "stop"],
]
