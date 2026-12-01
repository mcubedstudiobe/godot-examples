class_name Trail
extends Node3D
## A trail of sparks left along the plush's path: one every few ticks while it is in the air, each at the plush's real position
## that tick, shrinking and fading over a second. It draws what the plush did; it moves nothing.

const SPARK := preload("res://spark.gdshader")
const EVERY_TICKS := 3
const LIFE_SECONDS := 1.3
const POOL := 40
## How far behind the plush the sparks sit, so the plush is never behind one.
const BEHIND := 0.4

var jumper: Jumper
var enabled := false
var sparks: Array[MeshInstance3D] = []
var ages: Array[float] = []
var next := 0
var tick := 0
## True from a launch or a hop until the plush is back on something.
var flying := false


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.34, 0.34)
	var material := ShaderMaterial.new()
	material.shader = SPARK
	for i in POOL:
		var spark := MeshInstance3D.new()
		spark.mesh = quad
		spark.material_override = material
		spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spark.visible = false
		add_child(spark)
		sparks.append(spark)
		ages.append(1.0)
	jumper.took_off.connect(func() -> void: flying = true)
	jumper.landed.connect(func(_support: Object, _impact: float) -> void: flying = false)


func clear() -> void:
	tick = 0
	flying = false
	for i in POOL:
		ages[i] = 1.0
		sparks[i].visible = false


func _physics_process(delta: float) -> void:
	for i in POOL:
		if ages[i] < 1.0:
			ages[i] += delta / LIFE_SECONDS
			sparks[i].set_instance_shader_parameter(&"age", clampf(ages[i], 0.0, 1.0))
			if ages[i] >= 1.0:
				sparks[i].visible = false
	if enabled and flying:
		if tick % EVERY_TICKS == 0:
			var spark := sparks[next]
			spark.global_position = jumper.global_position + Vector3(0.0, 0.7, -BEHIND)
			spark.visible = true
			ages[next] = 0.0
			spark.set_instance_shader_parameter(&"age", 0.0)
			next = (next + 1) % POOL
		tick += 1
	else:
		tick = 0
