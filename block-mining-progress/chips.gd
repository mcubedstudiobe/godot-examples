class_name Chips
extends Node3D
## The rock chips and dust that fly off a rock. Every chip is a small smooth lump thrown from a seeded random generator and stepped
## by hand from the physics tick, so a tap or a burst throws the same chips every time. A chip falls under gravity, bounces
## a little off the floor, rolls to a stop, lies there for a moment and then shrinks away. Dust is a few soft puffs that swell
## and fade.

const SEED := 20261201
const PUFF_SHADER := preload("res://puff.gdshader")
const GRAVITY := 9.8
const BOUNCE := 0.32
## How quickly a chip loses its sideways speed while it rolls on the floor, and the speed below which it lies still.
const ROLL_DRAG := 5.5
const REST_SPEED := 0.35
## How long a chip lies on the floor before it shrinks away, and how long that takes.
const LINGER := 1.4
const SHRINK := 0.6
const VARIANTS := 6
const PUFF_LIFE := 0.85
const PUFF_SIZE_FROM := 0.12
const PUFF_SIZE_TO := 0.62

var rng := RandomNumberGenerator.new()
var chip_meshes: Array[ArrayMesh] = []
var chip_materials: Array[StandardMaterial3D] = []
var puff_mesh := QuadMesh.new()
var live: Array[Dictionary] = []
## The floor's height under the chips.
var floor_y := 0.0


func _ready() -> void:
	rng.seed = SEED
	for i in VARIANTS:
		chip_meshes.append(Shapes.lump(2, 31 + i * 7, Vector3(0.5, 0.36, 0.44), 0.4, 0.2, 0.0))
	for tone in [Color("#4a4a58"), Color("#6b6a78"), Color("#7a6857"), Color("#5a5666")]:
		var material := StandardMaterial3D.new()
		material.albedo_color = tone
		material.roughness = 0.82
		material.rim_enabled = true
		material.rim = 0.3
		material.rim_tint = 0.5
		chip_materials.append(material)
	puff_mesh.size = Vector2.ONE


func reset() -> void:
	rng.seed = SEED
	for p in live:
		(p["node"] as Node3D).queue_free()
	live.clear()


## Throw `count` chips from `at`. `size` is each chip's radius range in metres, `speed` the launch speed range, and `aim` the
## way they mostly go (the cone is `spread` wide, as the sideways share of the direction).
func throw(at: Vector3, count: int, size: Vector2, speed: Vector2, aim: Vector3, spread: float) -> void:
	for i in count:
		var node := MeshInstance3D.new()
		node.mesh = chip_meshes[rng.randi() % chip_meshes.size()]
		node.material_override = chip_materials[rng.randi() % chip_materials.size()]
		var radius := rng.randf_range(size.x, size.y)
		node.scale = Vector3(radius, radius * rng.randf_range(0.7, 1.1), radius * rng.randf_range(0.8, 1.2)) * 2.0
		add_child(node)
		node.global_position = at + Vector3(rng.randf_range(-0.04, 0.04), rng.randf_range(-0.02, 0.04), rng.randf_range(-0.04, 0.04))
		node.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
		var scatter := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.2, 0.6), rng.randf_range(-1.0, 1.0)) * spread
		var velocity := (aim.normalized() + scatter).normalized() * rng.randf_range(speed.x, speed.y)
		live.append({"kind": "chip", "node": node, "velocity": velocity, "radius": radius, "age": 0.0, "rest_age": -1.0, "scale": node.scale,
				"spin": Vector3(rng.randf_range(-9.0, 9.0), rng.randf_range(-9.0, 9.0), rng.randf_range(-9.0, 9.0))})


## A few soft puffs of dust from `at`, each drifting away and fading.
func dust(at: Vector3, count: int, size: float, lift: float) -> void:
	for i in count:
		var node := MeshInstance3D.new()
		node.mesh = puff_mesh
		var material := ShaderMaterial.new()
		material.shader = PUFF_SHADER
		material.set_shader_parameter(&"tint", Color(0.55, 0.55, 0.66).lerp(Color(0.72, 0.66, 0.6), rng.randf()))
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		var around := rng.randf() * TAU
		node.global_position = at + Vector3(cos(around), rng.randf_range(0.0, 0.1), sin(around)) * rng.randf_range(0.0, 0.14) * size
		live.append({"kind": "puff", "node": node, "material": material, "age": 0.0, "life": PUFF_LIFE * rng.randf_range(0.8, 1.15),
				"size": size * rng.randf_range(0.8, 1.2),
				"velocity": Vector3(cos(around) * 0.35, lift * rng.randf_range(0.5, 1.0), sin(around) * 0.35)})


func step(delta: float) -> void:
	for i in range(live.size() - 1, -1, -1):
		var p := live[i]
		var node: Node3D = p["node"]
		if p["kind"] == "chip":
			if not _step_chip(p, node, delta):
				node.queue_free()
				live.remove_at(i)
		else:
			p["age"] = float(p["age"]) + delta
			var along: float = float(p["age"]) / float(p["life"])
			if along >= 1.0:
				node.queue_free()
				live.remove_at(i)
				continue
			var velocity: Vector3 = p["velocity"]
			velocity *= 1.0 - 2.2 * delta
			p["velocity"] = velocity
			node.global_position += velocity * delta
			var grow := lerpf(PUFF_SIZE_FROM, PUFF_SIZE_TO, 1.0 - pow(1.0 - along, 2.0)) * float(p["size"])
			node.scale = Vector3.ONE * grow
			(p["material"] as ShaderMaterial).set_shader_parameter(&"alpha", 0.55 * (1.0 - along) * smoothstep(0.0, 0.08, along))


## One chip for one tick. False when it has shrunk to nothing.
func _step_chip(p: Dictionary, node: Node3D, delta: float) -> bool:
	p["age"] = float(p["age"]) + delta
	var radius: float = p["radius"]
	var velocity: Vector3 = p["velocity"]
	if float(p["rest_age"]) < 0.0:
		velocity.y -= GRAVITY * delta
		node.global_position += velocity * delta
		var spin: Vector3 = p["spin"]
		node.rotation += spin * delta
		if node.global_position.y < floor_y + radius * 0.5:
			node.global_position.y = floor_y + radius * 0.5
			if velocity.y < 0.0:
				velocity.y = -velocity.y * BOUNCE
			velocity.x *= 0.72
			velocity.z *= 0.72
			p["spin"] = spin * 0.6
			if velocity.length() < REST_SPEED * 2.0 and absf(velocity.y) < 0.6:
				velocity.y = 0.0
		if node.global_position.y <= floor_y + radius * 0.5 + 0.001:
			velocity.x *= maxf(1.0 - ROLL_DRAG * delta, 0.0)
			velocity.z *= maxf(1.0 - ROLL_DRAG * delta, 0.0)
			if Vector2(velocity.x, velocity.z).length() < REST_SPEED and absf(velocity.y) < 0.05:
				p["rest_age"] = 0.0
				velocity = Vector3.ZERO
		p["velocity"] = velocity
		return true
	p["rest_age"] = float(p["rest_age"]) + delta
	var shrink := 1.0 - clampf((float(p["rest_age"]) - LINGER) / SHRINK, 0.0, 1.0)
	if shrink <= 0.0:
		return false
	if shrink < 1.0:
		node.scale = (p["scale"] as Vector3) * shrink
	return true
