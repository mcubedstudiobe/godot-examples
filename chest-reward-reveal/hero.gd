class_name Hero
extends Node3D
## The hero: the Godot Plush in a pirate tricorn. It breathes and blinks all the time, and it
## reacts to the chest: it hops back when the lid bumps, leans in when the light spills out, looks
## underwhelmed when nothing happens, and catches the sword onto its own BoneAttachment3D and holds
## it out to the camera.
##
## Its tweens are bound to this node. While the tree is paused they run only because cave.gd sets
## this node to always process, which is the point of the lesson.

const Props := preload("res://props.gd")
const PLUSH_SCENE := preload("res://plush.tscn")

## Where the sword rides once caught, in the head bone's frame: the grip is low in front of the body,
## a little to the plush's right, with both paws on it. The blade is raised, leaning toward the camera
## and out to the side, so the face stays clear.
const HOLD_POSITION := Vector3(-0.16, -0.34, 0.66)
const HOLD_TURN := Vector3(42.0, 0.0, 20.0)
## A startled hop back: how far, how high and how long.
const HOP_BACK := 0.34
const HOP_HEIGHT := 0.2
const HOP_SECONDS := 0.34
## How far it leans in while the light spills, in degrees.
const LEAN_IN := 11.0
## The underwhelmed look: a half-closed eye, a tilted head and a slump.
const UNDERWHELMED_SQUINT := 0.45
const UNDERWHELMED_TILT := 9.0
const UNDERWHELMED_LEAN := -6.0
## It faces the chest at first, and turns to the camera to hold the sword out.
const FACING_CHEST := 58.0
const FACING_CAMERA := 8.0
const TURN_SECONDS := 0.5

var plush: Plush
var motion: PlushMotion
## The attachment on the head bone that carries the sword once it is caught.
var hold: BoneAttachment3D
var tween: Tween
var home := Vector3.ZERO
var hop := 0.0:
	set(value):
		hop = value
		_apply_hop()
var hop_direction := Vector3(-0.85, 0.0, 0.3).normalized()
var squash := 0.0:
	set(value):
		squash = value
		if plush != null:
			plush.scale = Vector3(1.0 + squash * 0.5, 1.0 - squash, 1.0 + squash * 0.5)


func _ready() -> void:
	home = position
	plush = PLUSH_SCENE.instantiate()
	add_child(plush)
	motion = plush.motion
	var skeleton := plush.skeleton
	# The hat rides the head bone, like everything the plush wears or carries.
	var worn := BoneAttachment3D.new()
	worn.bone_name = &"DEF-head"
	skeleton.add_child(worn)
	worn.add_child(Props.make_tricorn())
	hold = BoneAttachment3D.new()
	hold.name = "Hold"
	hold.bone_name = &"DEF-head"
	skeleton.add_child(hold)
	rotation_degrees.y = FACING_CHEST
	reset()


## The sword's pose on the attachment: in the head bone's frame.
## The hero is drawn larger than life, and the sword must keep its size when it is caught, so the
## pose carries the inverse of the hero's scale.
func hold_pose() -> Transform3D:
	return Transform3D(Basis.from_euler(HOLD_TURN * PI / 180.0).scaled(Vector3.ONE / scale.x), HOLD_POSITION)


## The sword's pose in the world, where the hand will be: used while the sword is still flying.
func hold_in_world() -> Transform3D:
	var skeleton := plush.skeleton
	return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(&"DEF-head")) * hold_pose()


func _apply_hop() -> void:
	position = home + hop_direction * (hop * HOP_BACK) + Vector3(0.0, sin(hop * PI) * HOP_HEIGHT, 0.0)


## A startled hop back from the chest, with a squash on the landing.
func hop_back() -> void:
	_stop()
	tween = create_tween()
	tween.tween_property(self, "hop", 1.0, HOP_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, "squash", -0.08, HOP_SECONDS * 0.5)
	tween.tween_property(self, "squash", 0.1, 0.07)
	tween.tween_property(self, "squash", 0.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Then it settles back where it was, a little more wary.
	tween.tween_property(self, "hop", 0.3, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Lean in toward the light.
func lean_in() -> void:
	var lean := create_tween().set_parallel()
	lean.tween_property(motion, "lean", LEAN_IN, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	lean.tween_property(motion, "rise", 0.03, 0.7)
	lean.tween_property(motion, "squint", 0.0, 0.3)
	lean.tween_property(motion, "tilt", 0.0, 0.4)


## Nothing happened, and the hero is not impressed.
func underwhelmed() -> void:
	var look := create_tween().set_parallel()
	look.tween_property(motion, "squint", UNDERWHELMED_SQUINT, 0.5)
	look.tween_property(motion, "tilt", UNDERWHELMED_TILT, 0.6).set_trans(Tween.TRANS_SINE)
	look.tween_property(motion, "lean", UNDERWHELMED_LEAN, 0.6).set_trans(Tween.TRANS_SINE)


## Turn to face a yaw (degrees).
func face(yaw: float, seconds: float = TURN_SECONDS) -> void:
	var turn := create_tween()
	turn.tween_property(self, "rotation_degrees:y", yaw, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Reach for the sword flying in, and settle back to normal height.
func reach_for(sword: Node3D, seconds: float) -> void:
	motion.item = sword
	motion.item_attached = false
	var r := create_tween().set_parallel()
	r.tween_property(motion, "reach", 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	r.tween_property(motion, "lean", 0.0, seconds)
	r.tween_property(motion, "rise", 0.0, seconds)
	r.tween_property(self, "hop", 0.0, seconds)


## The sword is in the hands: move it onto the bone attachment so the whole body carries it.
func catch(sword: Node3D) -> void:
	sword.reparent(hold, false)
	sword.transform = hold_pose()
	motion.item_local = hold_pose()
	motion.item_attached = true


func _stop() -> void:
	if tween != null:
		tween.kill()


func reset() -> void:
	_stop()
	hop = 0.0
	squash = 0.0
	rotation_degrees.y = FACING_CHEST
	if motion != null:
		motion.lean = 0.0
		motion.rise = 0.0
		motion.tilt = 0.0
		motion.look = 0.0
		motion.squint = 0.0
		motion.reach = 0.0
		motion.item = null
		motion.item_attached = false
