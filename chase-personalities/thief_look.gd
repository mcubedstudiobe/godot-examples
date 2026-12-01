class_name ThiefLook
extends Node3D
## What the thief looks like: a ginger plush in a striped sweater and a flat cap, running with a loaf held in both paws. The loaf
## is carried between the two paw targets, so it stays in the paws through every step. When the bakers have cornered it, it holds the loaf out and looks sheepish.

const PLUSH_SCENE := preload("res://plush.tscn")
const SIZE := 1.3
const FACE_BIAS := 0.45
const CAP_AT := Vector3(0.0, 1.19, -0.08)
const GINGER := Color(1.0, 0.62, 0.32)
## The paws, in the plush's own space: round the loaf in front of the chest, and held out to give it back.
const HOLD_L := Vector3(0.3, 0.5, 0.56)
const HOLD_R := Vector3(-0.3, 0.5, 0.56)
const OFFER_L := Vector3(0.3, 0.78, 0.82)
const OFFER_R := Vector3(-0.3, 0.78, 0.82)
## The loaf lies across both paws: it is carried in the plush's own space, at the middle of the two paw targets, so the paws and
## the loaf move as one. Its size is in plush units.
const LOAF_CENTRE := Vector3(0.0, 0.5, 0.56)
const LOAF_SCALE := 0.8

## The paws are out and the loaf is held for the taking.
signal offered

var thief: Thief
var plush: Plush
var cap: Node3D
var loaf: Node3D
var offer := 0.0
## Set once the loaf has been handed over: the paws drop.
var gave := false
var told := false
var arms := 1.0


func _ready() -> void:
	plush = PLUSH_SCENE.instantiate()
	plush.scale = Vector3.ONE * SIZE
	plush.outfit = 2
	plush.recolour = 1.0
	plush.body_colour = GINGER
	add_child(plush)
	cap = Gear.make_cap()
	plush.add_child(cap)
	cap.position = CAP_AT
	cap.rotation_degrees = Vector3(-12.0, 0.0, 0.0)
	plush.motion.follow(&"DEF-head", cap)
	loaf = Gear.make_loaf()
	plush.add_child(loaf)
	loaf.position = LOAF_CENTRE
	loaf.scale = Vector3.ONE * LOAF_SCALE
	var motion := plush.motion
	motion.arm_blend = 1.0
	motion.thumb_l = Vector3(0.0, 1.0, 0.0)
	motion.thumb_r = Vector3(0.0, 1.0, 0.0)
	motion.hand_l = HOLD_L
	motion.hand_r = HOLD_R
	reset()


func reset() -> void:
	offer = 0.0
	gave = false
	told = false
	arms = 1.0
	if loaf != null and loaf.get_parent() != plush:
		loaf.reparent(plush, false)
		loaf.position = LOAF_CENTRE
		loaf.rotation = Vector3.ZERO
		loaf.scale = Vector3.ONE * LOAF_SCALE
	if plush != null:
		plush.motion.arm_blend = 1.0
		plush.motion.hand_l = HOLD_L
		plush.motion.hand_r = HOLD_R
		plush.rotation.y = 0.0


func _physics_process(delta: float) -> void:
	var velocity := thief.velocity
	var speed := Vector2(velocity.x, velocity.z).length()
	var motion := plush.motion
	plush.drive(speed, SIZE)
	offer = move_toward(offer, 1.0 if thief.caught else 0.0, delta / 0.5)
	if offer >= 1.0 and not told:
		told = true
		offered.emit()
	arms = move_toward(arms, 0.0 if gave else 1.0, delta / 0.4)
	motion.arm_blend = arms
	if offer > 0.0:
		# Giving the loaf back, it turns to face the camera.
		plush.face(Vector3(0.0, 0.0, 1.0), delta, 1.0, 6.0)
	elif speed > 0.4:
		plush.face(velocity, delta, FACE_BIAS)
	var k := 1.0 - exp(-10.0 * delta)
	if loaf.get_parent() == plush:
		loaf.position = LOAF_CENTRE.lerp((OFFER_L + OFFER_R) * 0.5, offer)
	motion.hand_l = HOLD_L.lerp(OFFER_L, offer)
	motion.hand_r = HOLD_R.lerp(OFFER_R, offer)
	motion.pitch = lerpf(motion.pitch, 8.0 * offer, k)
	motion.lid = lerpf(motion.lid, 0.2 * offer, k)
	motion.wide = lerpf(motion.wide, 0.0 if offer > 0.0 else 0.3, k)
	motion.lean = lerpf(motion.lean, (7.0 if speed > 0.4 else 0.0) - 6.0 * offer, k)


## The loaf is in someone else's paws: the thief lets its arms drop.
func let_go() -> void:
	gave = true
