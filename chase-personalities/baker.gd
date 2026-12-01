class_name Baker
extends Node3D
## What a baker looks like: a Godot plush in a white coat and a tall hat in its own colour. It rides on a Chaser, runs when that
## body runs and, when the chaser is told to wait, stands wary and watches the thief. It never dances.

const PLUSH_SCENE := preload("res://plush.tscn")
## The plush is drawn this much larger than its collision capsule's own size, so it reads from above.
const SIZE := 1.3
const WATCH_BIAS := 0.25
const RUN_BIAS := 0.45
const HAT_AT := Vector3(0.0, 1.2, -0.1)

var chaser: Chaser
var thief: Thief
var colour := Color.WHITE
var plush: Plush
var toque: Node3D
## 0 to 1: a flinch after the thief is touched, fading out over FLINCH_SECONDS.
var flinch := 0.0
const FLINCH_SECONDS := 0.45


func _ready() -> void:
	plush = PLUSH_SCENE.instantiate()
	plush.scale = Vector3.ONE * SIZE
	plush.outfit = 1
	plush.accent = colour
	add_child(plush)
	toque = Gear.make_toque(colour)
	plush.add_child(toque)
	toque.position = HAT_AT
	toque.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	plush.motion.follow(&"DEF-head", toque)
	plush.motion.lid = 0.0
	reset()


func reset() -> void:
	flinch = 0.0
	if plush != null:
		plush.motion.reset()
		plush.rotation.y = 0.0


func touch() -> void:
	flinch = 1.0


func _physics_process(delta: float) -> void:
	var velocity := chaser.velocity
	var speed := Vector2(velocity.x, velocity.z).length()
	var motion := plush.motion
	plush.drive(speed, SIZE)
	flinch = maxf(flinch - delta / FLINCH_SECONDS, 0.0)
	if speed > 0.4:
		plush.face(velocity, delta, RUN_BIAS)
		motion.lean = lerpf(motion.lean, 9.0, 1.0 - exp(-8.0 * delta))
		motion.wide = lerpf(motion.wide, 0.35, 1.0 - exp(-6.0 * delta))
	else:
		var to_thief := thief.position - chaser.position
		plush.face(to_thief, delta, WATCH_BIAS, 5.0)
		motion.lean = lerpf(motion.lean, 0.0, 1.0 - exp(-8.0 * delta))
		motion.wide = lerpf(motion.wide, 0.0, 1.0 - exp(-6.0 * delta))
	motion.lean -= 14.0 * flinch
	motion.pitch = lerpf(motion.pitch, 0.0, 1.0 - exp(-8.0 * delta))
