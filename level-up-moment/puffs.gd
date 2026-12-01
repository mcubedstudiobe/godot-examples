class_name Puffs
extends Node3D
## The soil that flies when a turnip comes out: a handful of dark clumps thrown up and out that fall back and shrink away,
## and a few soft puffs of dust that swell and fade. Everything is placed from a seeded random generator and stepped by
## hand from the physics tick, so a pull throws the same soil every time.

const SEED := 20261201
const PUFF_SHADER := preload("res://puff.gdshader")
const GRAVITY := 9.0
const CLUMP_COUNT := 16
const CLUMP_LIFE := 0.8
const CLUMP_SIZE := Vector2(0.012, 0.032)
const CLUMP_SPEED := Vector2(1.1, 2.4)
const PUFF_COUNT := 6
const PUFF_LIFE := 0.8
const PUFF_SIZE_FROM := 0.1
const PUFF_SIZE_TO := 0.5

var rng := RandomNumberGenerator.new()
var clump_mesh := SphereMesh.new()
var puff_mesh := QuadMesh.new()
var soil_materials: Array[StandardMaterial3D] = []
var live: Array[Dictionary] = []


func _ready() -> void:
	rng.seed = SEED
	clump_mesh.radial_segments = 12
	clump_mesh.rings = 6
	clump_mesh.radius = 1.0
	clump_mesh.height = 2.0
	puff_mesh.size = Vector2.ONE
	for tone in [Color("#4a2f1c"), Color("#5d3b22"), Color("#3b2415")]:
		var material := StandardMaterial3D.new()
		material.albedo_color = tone
		material.roughness = 0.95
		soil_materials.append(material)


func reset() -> void:
	rng.seed = SEED
	for p in live:
		(p["node"] as Node3D).queue_free()
	live.clear()


## Throw soil from here. `size` scales how much and how far (1 for a small turnip, more for a giant one).
func burst(at: Vector3, size: float) -> void:
	for i in int(CLUMP_COUNT * size):
		var node := MeshInstance3D.new()
		node.mesh = clump_mesh
		node.material_override = soil_materials[rng.randi() % soil_materials.size()]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var scale_to := rng.randf_range(CLUMP_SIZE.x, CLUMP_SIZE.y) * size
		node.scale = Vector3(scale_to, scale_to * rng.randf_range(0.7, 1.0), scale_to)
		add_child(node)
		node.global_position = at + Vector3(rng.randf_range(-0.05, 0.05), 0.02, rng.randf_range(-0.05, 0.05)) * size
		var around := rng.randf() * TAU
		var speed := rng.randf_range(CLUMP_SPEED.x, CLUMP_SPEED.y) * sqrt(size)
		var velocity := Vector3(cos(around) * 0.55, 1.0, sin(around) * 0.55) * speed
		live.append({"kind": "clump", "node": node, "velocity": velocity, "age": 0.0, "life": CLUMP_LIFE * rng.randf_range(0.8, 1.1), "size": scale_to, "spin": rng.randf_range(-6.0, 6.0)})
	for i in PUFF_COUNT:
		var node := MeshInstance3D.new()
		node.mesh = puff_mesh
		var material := ShaderMaterial.new()
		material.shader = PUFF_SHADER
		material.set_shader_parameter(&"tint", Color(0.8, 0.66, 0.48).lerp(Color(0.95, 0.88, 0.72), rng.randf()))
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		var around := rng.randf() * TAU
		node.global_position = at + Vector3(cos(around), 0.0, sin(around)) * rng.randf_range(0.0, 0.12) * size + Vector3(0.0, 0.05, 0.0)
		live.append({"kind": "puff", "node": node, "material": material, "velocity": Vector3(cos(around) * 0.25, 0.3, sin(around) * 0.25) * size, "age": 0.0, "life": PUFF_LIFE * rng.randf_range(0.85, 1.1), "size": size * rng.randf_range(0.9, 1.25)})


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
		if p["kind"] == "clump":
			velocity.y -= GRAVITY * delta
			p["velocity"] = velocity
			node.global_position += velocity * delta
			node.rotation.x += float(p["spin"]) * delta
			var shrink := 1.0 - smoothstep(0.6, 1.0, along)
			var s := float(p["size"]) * shrink
			node.scale = Vector3(s, s * 0.85, s)
		else:
			velocity *= 1.0 - 2.0 * delta
			p["velocity"] = velocity
			node.global_position += velocity * delta
			var grow := lerpf(PUFF_SIZE_FROM, PUFF_SIZE_TO, 1.0 - pow(1.0 - along, 2.0)) * float(p["size"])
			node.scale = Vector3.ONE * grow
			(p["material"] as ShaderMaterial).set_shader_parameter(&"alpha", 0.8 * (1.0 - along) * smoothstep(0.0, 0.08, along))
