class_name Rock
extends Node3D
## One rounded rock chunk. Its body is a lump (no flat faces, no corners) in the stone shader, and the whole lesson hangs off
## one number: `progress`, 0 to 1, which the mine sets every frame while the button is held. The shader draws the fractures
## from it. The rock itself only knows how to take a hit: it is pushed a little away from the pick and springs back.

const SHADER := preload("res://rock.gdshader")
## Half extents of the chunk in metres, how rough it is and how squared up.
const SIZE := Vector3(0.46, 0.34, 0.4)
const ROUGH := 0.1
const CHUNK := 0.4
const FLAT_BASE := 0.2
## How far a tap pushes the rock along the pick's way and how much it squashes, at full strength, and how fast it settles.
const KICK_PUSH := 0.03
const KICK_SQUASH := 0.045
const KICK_DECAY := 11.0
## How long a new rock takes to rise out of the floor, and how far it overshoots on the way.
const APPEAR_SECONDS := 0.4
const APPEAR_OVERSHOOT := 1.9

var body := MeshInstance3D.new()
var material := ShaderMaterial.new()
var triangles: TriangleMesh
var seed_id := 0
## Where the pick lands, in the rock's own space: the shader's fractures start here.
var impact_local := Vector3.ZERO
var kick := 0.0
var push_dir := Vector3.FORWARD
var rest_position := Vector3.ZERO
## 0 to 1: how far a new rock has risen.
var grow := 1.0


func _ready() -> void:
	add_child(body)
	body.material_override = material
	material.shader = SHADER


## Build the lump for this seed.
func shape(seed_value: int) -> void:
	seed_id = seed_value
	var mesh := Shapes.lump(5, seed_value, SIZE, ROUGH, CHUNK, FLAT_BASE)
	body.mesh = mesh
	triangles = mesh.generate_triangle_mesh()
	material.set_shader_parameter(&"seed", float(seed_value % 17))
	set_progress(0.0)


## Slide the rock along `direction` until its surface meets `tip` (the world point where the pick lands), then tell the shader
## where the fractures start. `direction` points from the plush into the rock. `aside` moves the rock off the pick's line first, so
## the pick lands off its middle, on the side that shows to the camera.
func place_against(tip: Vector3, direction: Vector3, aside := Vector3.ZERO) -> void:
	var back := 0.7
	# Centre the rock under the pick's line first, so the ray from the tip always meets its surface.
	var lateral := tip - global_position
	lateral -= direction * lateral.dot(direction)
	lateral.y = 0.0
	global_position += lateral + aside
	for i in 3:
		var from := to_local(tip - direction * back)
		var hit: Dictionary = triangles.intersect_ray(from, global_basis.inverse() * direction)
		if hit.is_empty():
			break
		var travelled := from.distance_to(hit["position"])
		global_position += direction * (back - travelled)
	var from := to_local(tip - direction * 0.3)
	var final: Dictionary = triangles.intersect_ray(from, global_basis.inverse() * direction)
	impact_local = final["position"] if not final.is_empty() else to_local(global_position + Vector3(0.0, 0.2, 0.0))
	material.set_shader_parameter(&"impact", impact_local)
	rest_position = position
	push_dir = direction


## Point the main cracks at `world_point` (the player's view), so they fan out across the side of the rock that faces it.
func fan_toward(world_point: Vector3) -> void:
	material.set_shader_parameter(&"fan", (to_local(world_point) - impact_local).normalized())


## The mining progress, 0 to 1: the number the shader draws its fractures from.
func set_progress(value: float) -> void:
	material.set_shader_parameter(&"progress", value)


## Rise out of the floor: from nothing to full size, a little past it on the way.
func appear() -> void:
	grow = 0.0


## A tap landed: push and squash, then settle in `step()`.
func tap(strength := 1.0) -> void:
	kick = strength


func step(delta: float) -> void:
	kick = maxf(kick - delta * KICK_DECAY, 0.0) if kick > 0.0 else 0.0
	var k := kick * kick
	grow = move_toward(grow, 1.0, delta / APPEAR_SECONDS)
	var rise := 1.0 + (APPEAR_OVERSHOOT + 1.0) * pow(grow - 1.0, 3.0) + APPEAR_OVERSHOOT * pow(grow - 1.0, 2.0)
	position = rest_position + push_dir * KICK_PUSH * k
	scale = Vector3(1.0 + KICK_SQUASH * k * 0.5, 1.0 - KICK_SQUASH * k, 1.0 + KICK_SQUASH * k * 0.5) * maxf(rise, 0.001)
	material.set_shader_parameter(&"hit", k)
