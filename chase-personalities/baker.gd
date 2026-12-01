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
var lean := 0.0
## The loaf being taken, and how far the paws have come up (0 to 1).
var prize: Node3D
var reach := 0.0
var prize_from := Transform3D.IDENTITY
var carrying := false
## 0 to 1: a flinch after the thief is touched, fading out over FLINCH_SECONDS.
var flinch := 0.0
const FLINCH_SECONDS := 0.45
## The paws, in the plush's own space, held out to take the loaf, and how long they take to come up.
const TAKE_L := Vector3(0.3, 0.7, 0.62)
const TAKE_R := Vector3(-0.3, 0.7, 0.62)
const TAKE_SECONDS := 0.45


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
	lean = 0.0
	reach = 0.0
	prize = null
	carrying = false
	if plush != null:
		plush.motion.reset()
		plush.motion.arm_blend = 0.0
		plush.rotation.y = 0.0


func touch() -> void:
	flinch = 1.0


func _physics_process(delta: float) -> void:
	var velocity := chaser.velocity
	var speed := Vector2(velocity.x, velocity.z).length()
	var motion := plush.motion
	plush.drive(speed, SIZE)
	flinch = maxf(flinch - delta / FLINCH_SECONDS, 0.0)
	var base_lean := 0.0
	if prize != null:
		_take(delta)
		plush.face(thief.position - chaser.position, delta, WATCH_BIAS, 5.0)
	elif speed > 0.4:
		plush.face(velocity, delta, RUN_BIAS)
		base_lean = 9.0
		motion.wide = lerpf(motion.wide, 0.35, 1.0 - exp(-6.0 * delta))
	else:
		plush.face(thief.position - chaser.position, delta, WATCH_BIAS, 5.0)
		motion.wide = lerpf(motion.wide, 0.0, 1.0 - exp(-6.0 * delta))
	lean = lerpf(lean, base_lean, 1.0 - exp(-8.0 * delta))
	motion.lean = lean - 7.0 * flinch
	motion.pitch = lerpf(motion.pitch, 0.0 if prize == null else 10.0 * reach, 1.0 - exp(-8.0 * delta))


## Take the loaf from the thief's paws: the arms come up, the loaf rides over to the baker's hand bone and stays there.
func receive(loaf: Node3D, from: Thief) -> void:
	thief = from
	prize = loaf
	reach = 0.0
	carrying = false
	prize_from = loaf.global_transform
	loaf.reparent(plush.mount_r, true)
	plush.motion.hand_l = TAKE_L
	plush.motion.hand_r = TAKE_R


func _take(delta: float) -> void:
	reach = move_toward(reach, 1.0, delta / TAKE_SECONDS)
	plush.motion.arm_blend = reach
	if carrying:
		return
	# Until the paws are up, the loaf slides from the thief's paws to the middle of this baker's.
	var want := Transform3D(plush.global_transform.basis.orthonormalized(), plush.to_global(Vector3(0.0, 0.7, 0.62)))
	want.basis = want.basis.scaled_local(prize_from.basis.get_scale())
	var k := smoothstep(0.0, 1.0, reach)
	prize.global_transform = prize_from.interpolate_with(want, k)
	if reach >= 1.0:
		carrying = true
