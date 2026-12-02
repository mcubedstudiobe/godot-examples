class_name Glints
extends MultiMeshInstance3D
## A spray of soft sparkles. A burst throws `count` glints out of a point in a fan; each has its own speed, size and colour from a
## small seeded generator of its own (never the lesson's), and the whole spray is stepped by hand from the physics tick, so
## the same burst makes the same sparkles every run. Gravity pulls them down a little and each one fades over its life.

const SHADER := preload("res://glint.gdshader")
const MAX := 56
const LIFE := 0.95
const GRAVITY := 0.9

var rng := RandomNumberGenerator.new()
var born: PackedFloat32Array = []
var position_of: PackedVector3Array = []
var velocity_of: PackedVector3Array = []
var size_of: PackedFloat32Array = []
var mix_of: PackedFloat32Array = []
var phase_of: PackedFloat32Array = []
var life_of: PackedFloat32Array = []
var age_of: PackedFloat32Array = []
var next_slot := 0


func _ready() -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	multi.mesh = quad
	multi.instance_count = MAX
	multimesh = multi
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true
	global_transform = Transform3D.IDENTITY
	rng.seed = 20261203
	for i in MAX:
		born.append(0.0)
		position_of.append(Vector3.ZERO)
		velocity_of.append(Vector3.ZERO)
		size_of.append(0.0)
		mix_of.append(0.0)
		phase_of.append(0.0)
		life_of.append(1.0)
		age_of.append(2.0)
	reset()


func reset() -> void:
	rng.seed = 20261203
	next_slot = 0
	for i in MAX:
		age_of[i] = 2.0
		_place(i)


## Throw `count` glints out of `at` in a cone around `up`, each its own size. Every glint takes the next free slot.
func burst(at: Vector3, count: int, speed: float, size: float) -> void:
	for n in count:
		var i := next_slot
		next_slot = (next_slot + 1) % MAX
		var around := rng.randf() * TAU
		var spread := rng.randf_range(0.25, 1.0)
		# The fan leans away from the chance panel, which is on the right.
		var out := Vector3(cos(around) * spread - 0.3, 0.8 - 0.3 * spread, sin(around) * spread * 0.6)
		position_of[i] = at + out * 0.12
		velocity_of[i] = out.normalized() * speed * rng.randf_range(0.45, 1.0)
		size_of[i] = size * rng.randf_range(0.5, 1.15)
		mix_of[i] = rng.randf()
		phase_of[i] = rng.randf()
		life_of[i] = LIFE * rng.randf_range(0.7, 1.05)
		# Each glint is born a little after the click, so the spray opens out instead of flashing all at once.
		age_of[i] = -rng.randf_range(0.0, 0.3)


func step(delta: float) -> void:
	for i in MAX:
		if age_of[i] < 0.0:
			age_of[i] += delta
		elif age_of[i] <= life_of[i]:
			age_of[i] += delta
			velocity_of[i] = velocity_of[i] * (1.0 - 1.8 * delta) + Vector3(0.0, -GRAVITY * delta, 0.0)
			position_of[i] += velocity_of[i] * delta
		_place(i)


func _place(i: int) -> void:
	var along := age_of[i] / life_of[i]
	var shown := along <= 1.0
	var size := size_of[i] * (1.0 if shown else 0.0)
	multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * maxf(size, 0.0001)), position_of[i]))
	multimesh.set_instance_custom_data(i, Color(clampf(along, 0.0, 1.0), size_of[i], mix_of[i], phase_of[i]))
