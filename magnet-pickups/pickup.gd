class_name Pickup
extends Area3D
## One coin or gem lying on the path. It is only a place and a bit of state; loot.gd moves it.

enum State { LYING, LIFTING, WOBBLING, HOMING, GONE }

## What it is worth on the counter.
const COIN_VALUE := 1
const GEM_VALUE := 5

var state := State.LYING
var gem := -1
var last := false
var home := Vector3.ZERO
## Seconds in the current state, and the speed it is flying at while it homes in.
var clock := 0.0
var speed := 0.0
var phase := 0.0
var visual: Node3D
var glint: MeshInstance3D
var shadow: MeshInstance3D
var body_material: ShaderMaterial


func value() -> int:
	return COIN_VALUE if gem < 0 else GEM_VALUE
