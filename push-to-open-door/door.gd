class_name Door
extends Node3D
## The lesson. A door you push open with the mouse, in four steps. Press 0 for the plain version (E swings the door open at once),
## then 1 to 4 to turn each step on, each on top of the one before. Every knob is a named constant here and every number the door
## does comes from the physics ticks, so a run repeats exactly.
##
##   step 1  HINGE     the door is a RigidBody3D on a HingeJoint3D, and sideways mouse motion turns it as torque
##   step 2  DARK      the far room is lit so faintly that the opening gap shows black first; the light rises as the door opens
##   step 3  GROAN     a groan on the hinge: its volume and pitch follow the door's angular speed, and it goes quiet when the door is still
##   step 4  MOMENTUM  a low angular damping, so the door keeps swinging a little after the mouse stops
##
## The plain version (step 0) never reads the mouse: E swings the door open in one tick, with the far room lit.

signal snapped_open

enum Step { PLAIN, HINGE, DARK, GROAN, MOMENTUM }

const GROAN_SOUND := preload("res://sounds/groan.wav")
const LATCH_SOUND := preload("res://sounds/latch.wav")

## The door leaf (metres, kilograms) and how far it may swing. The hinge is on its left edge, so it opens away from you.
const DOOR_WIDTH := 0.94
const DOOR_HEIGHT := 1.96
const DOOR_THICKNESS := 0.07
const DOOR_MASS := 14.0
const OPEN_LIMIT_DEGREES := 100.0
## The plain version swings the door to this angle in one tick.
const SNAP_OPEN_DEGREES := 96.0
## Step one: newton metres of torque for each pixel the mouse moved in a tick, and the most pixels one tick may count.
const MOUSE_TORQUE := 1.2
const MOUSE_PIXELS_MAX := 30.0
## Steps one to three: a stiff damping, so the door stops almost as soon as the mouse does.
const STIFF_DAMP := 9.0
## Step two: how lit the far room is while the door is shut (0 to 1), and the door angles over which it rises to full.
const FAR_ROOM_DARK := 0.045
const LIGHT_RISES_FROM_DEGREES := 24.0
const LIGHT_RISES_TO_DEGREES := 80.0
## Step three: the groan's pitch and volume at the slowest and the fastest turn, in radians a second. It is silent below the first.
const GROAN_SILENT_BELOW := 0.03
const GROAN_FULL_SPEED := 0.45
const GROAN_PITCH_SLOW := 0.78
const GROAN_PITCH_FAST := 1.28
const GROAN_DB_SLOW := -20.0
const GROAN_DB_FAST := 3.0
const GROAN_SMOOTH_RATE := 18.0
## How fast the volume sinks to silence when the door is still, so the groan fades out and never cuts off.
const GROAN_FADE_RATE := 7.0
const GROAN_SILENT_DB := -80.0
## Step four: a low damping, so the door drifts on after the mouse stops.
const DRIFT_DAMP := 1.5

@export var step: Step = Step.MOMENTUM

## The wall the hinge is fixed to, the door and the joint between them.
var frame := StaticBody3D.new()
var body := RigidBody3D.new()
var hinge := HingeJoint3D.new()
var groan := AudioStreamPlayer3D.new()
var latch := AudioStreamPlayer3D.new()
## Mouse pixels counted since the last physics tick, and what the last tick used (the capture's logs read these).
var pending_pixels := 0.0
var last_pixels := 0.0
var last_torque := 0.0
## The turning speed the groan follows, eased so the volume never steps.
var heard_speed := 0.0
var snapped := false


func _ready() -> void:
	add_child(frame)
	add_child(body)
	body.mass = DOOR_MASS
	body.gravity_scale = 0.0
	body.can_sleep = false
	body.angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	body.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	body.linear_damp = 1.0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(DOOR_WIDTH, DOOR_HEIGHT, DOOR_THICKNESS)
	shape.shape = box
	shape.position = Vector3(DOOR_WIDTH * 0.5, DOOR_HEIGHT * 0.5, 0.0)
	body.add_child(shape)
	body.collision_layer = 0
	body.collision_mask = 0
	frame.collision_layer = 0
	frame.collision_mask = 0
	# The joint's own Z axis is the hinge's axis: stand it up, so the door turns about the vertical.
	hinge.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	add_child(hinge)
	hinge.node_a = hinge.get_path_to(frame)
	hinge.node_b = hinge.get_path_to(body)
	hinge.set_flag(HingeJoint3D.FLAG_USE_LIMIT, true)
	hinge.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, 0.0)
	hinge.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, deg_to_rad(OPEN_LIMIT_DEGREES))
	groan.stream = _looped(GROAN_SOUND)
	groan.volume_db = -80.0
	groan.unit_size = 4.0
	body.add_child(groan)
	groan.position = Vector3(DOOR_WIDTH * 0.9, 1.0, 0.0)
	latch.stream = LATCH_SOUND
	latch.volume_db = -6.0
	latch.unit_size = 4.0
	add_child(latch)
	latch.position = Vector3(DOOR_WIDTH * 0.9, 1.0, 0.0)
	reset()


## A copy of a sound that loops over its whole length, so the groan never ends while the door turns.
func _looped(sound: AudioStreamWAV) -> AudioStreamWAV:
	var looped: AudioStreamWAV = sound.duplicate()
	looped.loop_mode = AudioStreamWAV.LOOP_FORWARD
	looped.loop_begin = 0
	looped.loop_end = int(looped.get_length() * looped.mix_rate)
	return looped


## Back to a shut door: no turning, no mouse counted, no groan. The wall is where the door was built.
func reset() -> void:
	snapped = false
	pending_pixels = 0.0
	last_pixels = 0.0
	last_torque = 0.0
	heard_speed = 0.0
	_turn_to(0.0)
	body.angular_damp = DRIFT_DAMP if step >= Step.MOMENTUM else STIFF_DAMP
	groan.pitch_scale = GROAN_PITCH_SLOW
	groan.volume_db = -80.0
	if not groan.playing and is_inside_tree():
		groan.play()


## Put the door at this angle with no motion at all, through the physics server, which is what moves a body that is in a joint.
func _turn_to(degrees: float) -> void:
	var at := global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)), Vector3.ZERO)
	PhysicsServer3D.body_set_state(body.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, at)
	PhysicsServer3D.body_set_state(body.get_rid(), PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, Vector3.ZERO)
	PhysicsServer3D.body_set_state(body.get_rid(), PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, Vector3.ZERO)
	body.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)), Vector3.ZERO)


## How far the door is open, in degrees: 0 shut, positive away from you.
func angle_degrees() -> float:
	var x := body.transform.basis.x
	return rad_to_deg(atan2(-x.z, x.x))


## How fast it is turning, in radians a second.
func speed() -> float:
	return absf(body.angular_velocity.y)


## Step two: how lit the far room is, 0 to 1. The plain door and the first step light it fully; from step two it is almost black
## until the door has swung wide enough to let the light out, and then it rises smoothly with the angle.
func far_room_light() -> float:
	if step < Step.DARK:
		return 1.0
	return lerpf(FAR_ROOM_DARK, 1.0, smoothstep(LIGHT_RISES_FROM_DEGREES, LIGHT_RISES_TO_DEGREES, angle_degrees()))


## The mouse moved sideways by this many pixels.
func push(pixels: float) -> void:
	pending_pixels += pixels


## The plain version: the latch lifts and the door swings open in one tick.
func snap_open() -> void:
	if snapped or step != Step.PLAIN:
		return
	snapped = true
	_turn_to(SNAP_OPEN_DEGREES)
	latch.play()
	snapped_open.emit()


func _physics_process(delta: float) -> void:
	body.angular_damp = DRIFT_DAMP if step >= Step.MOMENTUM else STIFF_DAMP
	last_pixels = clampf(pending_pixels, -MOUSE_PIXELS_MAX, MOUSE_PIXELS_MAX) if step >= Step.HINGE else 0.0
	pending_pixels = 0.0
	# Step one: the mouse turns the door. Sideways motion in a tick becomes torque about the hinge for that tick.
	last_torque = last_pixels * MOUSE_TORQUE
	body.apply_torque(Vector3.UP * last_torque)
	# Step three: the groan follows how fast the door is turning.
	heard_speed = lerpf(heard_speed, speed(), 1.0 - exp(-GROAN_SMOOTH_RATE * delta))
	if step >= Step.GROAN and heard_speed > GROAN_SILENT_BELOW:
		var t := clampf(heard_speed / GROAN_FULL_SPEED, 0.0, 1.0)
		groan.pitch_scale = lerpf(GROAN_PITCH_SLOW, GROAN_PITCH_FAST, t)
		groan.volume_db = lerpf(GROAN_DB_SLOW, GROAN_DB_FAST, t)
	else:
		groan.volume_db = lerpf(groan.volume_db, GROAN_SILENT_DB, 1.0 - exp(-GROAN_FADE_RATE * delta))
