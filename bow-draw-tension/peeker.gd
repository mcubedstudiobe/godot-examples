class_name Peeker
extends Plush
## The nervous plush behind the hay bales. It peeks out past the end of the stack, watching the archer, and every time the draw
## tightens it ducks back out of sight; after the arrow lands it creeps out again. It is never hit: the arrows stop in the target
## face in front of the bales. It breathes, blinks and trembles a little, and its face stays toward the camera.

enum State { PEEKING, DUCKING, HIDDEN, EMERGING }

## Where it stands: out past the end of the bales (z), tucked in behind them, and how far it sinks when it crouches. The plush
## stands a little way behind the stack (x), on the lawn.
const PEEK_AT := Vector3(4.4, 0.0, 1.38)
const HIDE_AT := Vector3(4.4, -0.8, 1.38)
const DUCK_SECONDS := 0.3
const EMERGE_SECONDS := 1.0
const POSE_RATE := 10.0
## Its paws: clutching the bale's edge while it peeks, over its head when it ducks.
const PAWS_PEEK_L := Vector3(0.34, 0.58, 0.3)
const PAWS_PEEK_R := Vector3(-0.3, 0.52, 0.28)
const PAWS_DUCK_L := Vector3(0.3, 1.05, 0.14)
const PAWS_DUCK_R := Vector3(-0.3, 1.05, 0.14)
const DYE := Color("#8fa8ff")

var state := State.PEEKING
var tween: Tween
var clock := 0.0
var goal_hand_l := PAWS_PEEK_L
var goal_hand_r := PAWS_PEEK_R
var goal_wide := 0.0
var goal_strain := 0.12
var goal_lean := 0.0
var goal_pitch := 0.0
var goal_mouth := Vector3.ZERO
var look_toward := 0.0
## A quick shiver on a thunk: how far through it, 1 to 0.
var flinch := 0.0


func _dress() -> void:
	tint.set_shader_parameter(&"outfit", 2)
	tint.set_shader_parameter(&"dye", DYE)
	tint.set_shader_parameter(&"dye_amount", 0.85)
	motion.thumb_l = Vector3.UP
	motion.thumb_r = Vector3.UP
	motion.elbow_l = Vector3(0.6, -1.0, -0.2)
	motion.elbow_r = Vector3(-0.6, -1.0, -0.2)
	_make_cap()
	reset_pose()


func reset_pose() -> void:
	if tween != null:
		tween.kill()
	state = State.PEEKING
	clock = 0.0
	flinch = 0.0
	position = PEEK_AT
	goal_hand_l = PAWS_PEEK_L
	goal_hand_r = PAWS_PEEK_R
	goal_wide = 0.0
	goal_strain = 0.12
	goal_lean = 0.0
	goal_pitch = 0.0
	goal_mouth = Vector3.ZERO
	motion.reset()
	motion.arm_stretch = 1.6
	motion.hand_l = goal_hand_l
	motion.hand_r = goal_hand_r
	motion.strain = goal_strain
	mouth_now = Vector3.ZERO
	update_mouth()


func is_hidden() -> bool:
	return state == State.HIDDEN


func is_peeking() -> bool:
	return state == State.PEEKING or state == State.EMERGING


## The draw tightened: it ducks back behind the bales, wide-eyed, paws over its head.
func duck() -> void:
	if state == State.DUCKING or state == State.HIDDEN:
		return
	if tween != null:
		tween.kill()
	state = State.DUCKING
	goal_hand_l = PAWS_DUCK_L
	goal_hand_r = PAWS_DUCK_R
	goal_wide = 0.9
	goal_strain = 0.7
	goal_lean = 14.0
	goal_pitch = 8.0
	goal_mouth = Vector3(0.45, 0.2, 0.0)
	tween = create_tween()
	tween.tween_property(self, "position", HIDE_AT, DUCK_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: state = State.HIDDEN)


## The arrow has landed: it creeps back out, slowly, and its paws go back to the bale's edge.
func emerge() -> void:
	if state == State.PEEKING or state == State.EMERGING:
		return
	if tween != null:
		tween.kill()
	state = State.EMERGING
	goal_hand_l = PAWS_PEEK_L
	goal_hand_r = PAWS_PEEK_R
	goal_wide = 0.35
	goal_strain = 0.18
	goal_lean = 0.0
	goal_pitch = 0.0
	goal_mouth = Vector3.ZERO
	tween = create_tween()
	tween.tween_property(self, "position", PEEK_AT, EMERGE_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void:
		state = State.PEEKING
		goal_wide = 0.0)


## A thunk close by: it shivers for a moment.
func shiver() -> void:
	flinch = 1.0


func step(d: float) -> void:
	clock += d
	flinch = maxf(flinch - d * 3.2, 0.0)
	var k := 1.0 - exp(-POSE_RATE * d)
	motion.hand_l = motion.hand_l.lerp(goal_hand_l, k)
	motion.hand_r = motion.hand_r.lerp(goal_hand_r, k)
	motion.wide = lerpf(motion.wide, goal_wide, k)
	motion.strain = lerpf(motion.strain, goal_strain + 0.5 * flinch, k)
	motion.lean = lerpf(motion.lean, goal_lean + 6.0 * flinch, k)
	motion.pitch = lerpf(motion.pitch, goal_pitch, k)
	motion.look_yaw = look_toward
	mouth_now = mouth_now.lerp(goal_mouth, 1.0 - exp(-14.0 * d))
	update_mouth()


## A floppy bucket hat in pale canvas, riding on the head bone.
func _make_cap() -> void:
	var cap := Node3D.new()
	var canvas := StandardMaterial3D.new()
	canvas.albedo_color = Color("#f4ecd8")
	canvas.roughness = 0.9
	var band := StandardMaterial3D.new()
	band.albedo_color = Color("#2d7fd6")
	band.roughness = 0.8
	var profile := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.3, 0.0), Vector2(0.41, -0.03), Vector2(0.43, -0.07), Vector2(0.36, -0.05), Vector2(0.3, 0.06),
		Vector2(0.27, 0.16), Vector2(0.18, 0.22), Vector2(0.0, 0.235),
	])
	var crown := MeshInstance3D.new()
	crown.mesh = Lathe.mesh(profile, 32, true)
	crown.material_override = canvas
	cap.add_child(crown)
	var ring := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.29
	cylinder.bottom_radius = 0.3
	cylinder.height = 0.05
	cylinder.radial_segments = 28
	cylinder.rings = 1
	ring.mesh = cylinder
	ring.material_override = band
	ring.position = Vector3(0.0, 0.06, 0.0)
	cap.add_child(ring)
	add_child(cap)
	cap.position = Vector3(0.0, 1.13, -0.02)
	cap.rotation_degrees = Vector3(-6.0, 0.0, -7.0)
	motion.follow(&"DEF-head", cap)
