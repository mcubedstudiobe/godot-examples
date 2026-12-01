class_name Puffs
extends Node3D
## Soft puffs of mist: round blobs with no edge that swell, drift and fade. They come out of the capsule's mouth when the cork
## pops, and a few puff up from the grass where the capsule lands. A seeded generator of their own places them, and they are
## stepped by hand from the physics tick, so the same pop puffs the same way every run.

const SEED := 20261203
const SHADER := preload("res://puff.gdshader")
const LIFE := 0.7
const SIZE_FROM := 0.08
const SIZE_TO := 0.34

var rng := RandomNumberGenerator.new()
var mesh := QuadMesh.new()
var live: Array[Dictionary] = []


func _ready() -> void:
	rng.seed = SEED
	mesh.size = Vector2.ONE


func reset() -> void:
	rng.seed = SEED
	for p in live:
		(p["node"] as Node3D).queue_free()
	live.clear()


## `count` puffs round `at`, drifting up and out; `size` scales how big they grow and `tint` is their colour.
func burst(at: Vector3, count: int, size: float, tint: Color, rise := 0.45) -> void:
	for i in count:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		var material := ShaderMaterial.new()
		material.shader = SHADER
		material.set_shader_parameter(&"tint", tint)
		material.set_shader_parameter(&"alpha", 0.0)
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		var around := rng.randf() * TAU
		node.global_position = at + Vector3(cos(around), rng.randf_range(-0.2, 0.4), sin(around)) * rng.randf_range(0.0, 0.06)
		live.append({
			"node": node, "material": material, "age": 0.0, "life": LIFE * rng.randf_range(0.8, 1.15), "size": size * rng.randf_range(0.8, 1.2),
			"velocity": Vector3(cos(around) * 0.35, rise * rng.randf_range(0.6, 1.1), sin(around) * 0.25),
		})


func step(delta: float) -> void:
	for i in range(live.size() - 1, -1, -1):
		var p := live[i]
		var node: Node3D = p["node"]
		p["age"] = float(p["age"]) + delta
		var along := float(p["age"]) / float(p["life"])
		if along >= 1.0:
			node.queue_free()
			live.remove_at(i)
			continue
		var velocity: Vector3 = p["velocity"]
		velocity *= 1.0 - 2.2 * delta
		p["velocity"] = velocity
		node.global_position += velocity * delta
		node.scale = Vector3.ONE * lerpf(SIZE_FROM, SIZE_TO, 1.0 - pow(1.0 - along, 2.0)) * float(p["size"])
		(p["material"] as ShaderMaterial).set_shader_parameter(&"alpha", 0.55 * (1.0 - along) * smoothstep(0.0, 0.12, along))
