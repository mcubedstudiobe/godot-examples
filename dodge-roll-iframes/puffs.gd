class_name Puffs
extends Node3D
## Puffs of dust: soft round blobs that billboard to the camera, kicked up where the plush pushes off
## and breathed out of a stone head. All of them live in one MultiMesh and are moved from code each
## physics tick, so they replay the same way every run.

const SHADER := preload("res://puff.gdshader")
const MAX_PUFFS := 128
## How long a puff lives, how fast the dust slows and how much it grows, as a multiple of its start size.
const LIFE := 0.65
const DRAG := 3.0
const GROWTH := 2.6

var multimesh := MultiMesh.new()
var items: Array[Dictionary] = []


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var material := ShaderMaterial.new()
	material.shader = SHADER
	quad.material = material
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = quad
	multimesh.instance_count = MAX_PUFFS
	multimesh.visible_instance_count = 0
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.extra_cull_margin = 8.0
	add_child(instance)


## Kick up `count` puffs at `at`: backward along the floor, to either side, and a little up.
func burst(at: Vector3, count: int, rng: RandomNumberGenerator, tint := Color(0.86, 0.72, 0.5), size := 0.34, kick := Vector3(-1.6, 0.7, 1.0)) -> void:
	for i in count:
		if items.size() >= MAX_PUFFS:
			break
		var v := Vector3(kick.x * rng.randf_range(0.4, 1.0), kick.y * rng.randf_range(0.3, 1.0), kick.z * rng.randf_range(-1.0, 1.0))
		items.append({
			"pos": at + Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(0.0, 0.08), rng.randf_range(-0.15, 0.15)),
			"vel": v, "age": rng.randf_range(0.0, 0.05), "size": size * rng.randf_range(0.6, 1.2), "tint": tint,
		})


func step(delta: float) -> void:
	for i in range(items.size() - 1, -1, -1):
		var p := items[i]
		p["age"] += delta
		if p["age"] >= LIFE:
			items.remove_at(i)
			continue
		p["vel"] = (p["vel"] as Vector3) * exp(-DRAG * delta)
		p["pos"] = (p["pos"] as Vector3) + (p["vel"] as Vector3) * delta
	multimesh.visible_instance_count = items.size()
	for i in items.size():
		var p := items[i]
		var k: float = p["age"] / LIFE
		var size: float = p["size"] * (1.0 + GROWTH * (1.0 - pow(1.0 - k, 2.0)))
		var t := Transform3D(Basis.IDENTITY.scaled(Vector3(size, size, size)), p["pos"])
		multimesh.set_instance_transform(i, t)
		var c: Color = p["tint"]
		c.a = 0.6 * pow(1.0 - k, 1.4) * smoothstep(0.0, 0.08, p["age"])
		multimesh.set_instance_color(i, c)


func clear() -> void:
	items.clear()
	multimesh.visible_instance_count = 0
