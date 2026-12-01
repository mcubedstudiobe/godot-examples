class_name Boss
extends Plush
## The boss: a big plush in a horned helmet with a foam club in its right hand. In phase one it is lazy: a slow
## overhead slam, then a yawn. In phase two it draws on a different set: a spinning sweep and a jump slam.
##
## This file is how the boss moves. What it does and when is decided in phase_director.gd; the boss only performs the
## action it is given, and says when its club lands. It never dances: between actions it breathes, blinks and shifts
## its weight, and its face stays turned toward the camera through every action.
##
## Every action is a list of keys, [seconds, pose, ease], like a small animation: the pose at each key is eased in from
## the one before. A pose holds where each hand should be (the plush's own space: +Y up, +Z in front, +X to its left,
## in metres), which way each elbow bends, and how the body, head and eyes sit.

## The club has hit the floor (a slam), or the jump has landed. `point` is where, in the world.
signal struck(kind: StringName, point: Vector3)
## An action ran to its end.
signal finished(kind: StringName)

## The plush's own scale: 1.7 times the knight's, and the knight is scaled up to a metre.
const SIZE := 3.06
## How long the club is in the world, grip to head, in metres. Its direction is part of every pose (`club`, in the boss's
## own space): the grip stays in the hand and the head swings where the pose says, so the slam really goes up and down.
const CLUB_LENGTH := 2.4
## The eyelids hang this far down when the boss is lazy and when it is angry (0 open, 1 shut).
const LID_LAZY := 0.3
const LID_ANGRY := 0.55
## How high the jump carries the boss, in metres: a clear leap off the floor, so it reads as a different attack.
const JUMP_HEIGHT := 1.25
## Where on the boss's body the knight's cuts aim, in turn: a height above the floor and a distance out from its middle,
## in metres. They are low, at the boss's belt and thighs, so the knight's sword stays below its own face.
const HIT_POINTS := [Vector2(1.0, 1.05), Vector2(0.75, 0.8), Vector2(0.9, 0.95)]

const REST := {
	&"hr": Vector3(-0.42, 0.4, 0.3), &"er": Vector3(-0.6, -1.0, -0.2),
	&"hl": Vector3(0.45, 0.36, 0.1), &"el": Vector3(0.6, -1.0, -0.2),
	&"lean": 7.0, &"pitch": 9.0, &"tilt": 0.0, &"look": 0.0, &"shift": Vector3(0.0, -0.02, 0.0), &"lid": 0.3, &"wide": 0.0,
	&"club": Vector3(-0.5, 0.85, 0.2),
}
const READY := {
	&"hr": Vector3(-0.4, 0.55, 0.36), &"er": Vector3(-0.6, -1.0, -0.2),
	&"hl": Vector3(0.42, 0.5, 0.26), &"el": Vector3(0.6, -1.0, -0.2),
	&"lean": 9.0, &"pitch": 4.0, &"tilt": 0.0, &"look": 0.0, &"shift": Vector3(0.0, -0.03, 0.04), &"lid": 0.55, &"wide": 0.0,
	&"club": Vector3(-0.45, 0.75, 0.5),
}
const RAISED := {
	&"hr": Vector3(-0.62, 1.0, -0.08), &"er": Vector3(-1.0, -0.2, -0.6),
	&"hl": Vector3(0.62, 0.95, -0.08), &"el": Vector3(1.0, -0.2, -0.6),
	&"lean": -14.0, &"pitch": -6.0, &"tilt": 0.0, &"look": 0.0, &"shift": Vector3(0.0, 0.03, -0.12), &"lid": 0.3, &"wide": 0.0,
	&"club": Vector3(-0.2, 1.0, -0.3),
}
const SMASHED := {
	&"hr": Vector3(-0.3, 0.5, 0.64), &"er": Vector3(-0.7, 0.3, -1.0),
	&"hl": Vector3(0.3, 0.46, 0.58), &"el": Vector3(0.7, 0.3, -1.0),
	&"lean": 28.0, &"pitch": 12.0, &"tilt": 0.0, &"look": 0.0, &"shift": Vector3(0.0, -0.05, 0.28), &"lid": 0.3, &"wide": 0.0,
	&"club": Vector3(-0.1, -0.5, 0.86),
}
const STRETCH := {
	&"hr": Vector3(-0.52, 0.98, 0.04), &"er": Vector3(-1.0, -0.2, -0.4),
	&"hl": Vector3(0.52, 0.98, 0.04), &"el": Vector3(1.0, -0.2, -0.4),
	&"lean": -9.0, &"pitch": -24.0, &"tilt": 4.0, &"look": 0.0, &"shift": Vector3(0.0, 0.04, -0.04), &"lid": 1.0, &"wide": 0.0,
	&"club": Vector3(-0.15, 1.0, -0.1),
}
const STOP := {
	&"hr": Vector3(-0.38, 0.34, 0.36), &"er": Vector3(-0.6, -1.0, -0.2),
	&"hl": Vector3(0.62, 0.95, 0.3), &"el": Vector3(0.7, -0.4, -1.0),
	&"lean": 3.0, &"pitch": -3.0, &"tilt": 3.0, &"look": 0.0, &"shift": Vector3(0.0, -0.01, 0.0), &"lid": 0.35, &"wide": 0.0,
	&"club": Vector3(-0.5, 0.85, 0.2),
}
const ROAR := {
	&"hr": Vector3(-0.85, 0.95, 0.05), &"er": Vector3(-1.0, -0.4, -0.2),
	&"hl": Vector3(0.85, 0.95, 0.05), &"el": Vector3(1.0, -0.4, -0.2),
	&"lean": -12.0, &"pitch": -16.0, &"tilt": 0.0, &"look": 0.0, &"shift": Vector3(0.0, 0.05, -0.05), &"lid": 0.6, &"wide": 0.0,
	&"club": Vector3(-0.6, 0.8, 0.0),
}
const SWEEP_OUT := {
	&"hr": Vector3(-0.5, 0.52, 0.2), &"er": Vector3(-0.8, -1.0, 0.4),
	&"hl": Vector3(0.4, 0.52, 0.22), &"el": Vector3(0.6, -1.0, 0.3),
	&"lean": 12.0, &"pitch": 4.0, &"tilt": 0.0, &"look": 0.0, &"shift": Vector3(0.0, -0.02, 0.0), &"lid": 0.55, &"wide": 0.0,
	&"club": Vector3(-0.95, 0.05, 0.3),
}
const CROUCH := {
	&"hr": Vector3(-0.34, 0.5, 0.2), &"er": Vector3(-0.7, -1.0, -0.3),
	&"hl": Vector3(0.34, 0.5, 0.2), &"el": Vector3(0.7, -1.0, -0.3),
	&"lean": 18.0, &"pitch": 8.0, &"tilt": 0.0, &"look": 0.0, &"shift": Vector3(0.0, -0.12, 0.05), &"lid": 0.55, &"wide": 0.0,
	&"club": Vector3(-0.3, 0.6, -0.6),
}

## Each action: [seconds, pose, ease] keys. The first key is where the action starts from.
const ACTIONS := {
	&"slam": [[0.0, REST, 1.0], [0.95, RAISED, -1.8], [1.2, RAISED, 1.0], [1.4, SMASHED, 2.6], [1.8, SMASHED, 1.0], [2.7, REST, -1.5]],
	&"yawn": [[0.0, REST, 1.0], [0.6, STRETCH, -1.6], [1.3, STRETCH, 1.0], [2.0, REST, -1.4]],
	&"stop": [[0.0, REST, 1.0], [0.3, STOP, -1.8], [600.0, STOP, 1.0]],
	&"roar": [[0.0, STOP, 1.0], [0.25, ROAR, -2.0], [1.05, ROAR, 1.0], [1.5, READY, -1.4]],
	&"sweep": [[0.0, READY, 1.0], [0.4, SWEEP_OUT, -1.6], [1.4, SWEEP_OUT, 1.0], [1.9, READY, -1.4]],
	&"jump_slam": [[0.0, READY, 1.0], [0.35, CROUCH, -1.6], [0.6, RAISED, -1.2], [1.3, RAISED, 1.0], [1.5, SMASHED, 2.6], [1.9, SMASHED, 1.0], [2.6, READY, -1.5]],
}
## Where in each action the club lands (seconds), for the actions that land it.
const CONTACT := {&"slam": 1.4, &"jump_slam": 1.5}
## The sweep's body turns once about the vertical between these two seconds.
const SWEEP_SPIN_FROM := 0.4
const SWEEP_SPIN_TO := 1.4
## The jump leaves the floor and comes back to it between these two seconds.
const JUMP_FROM := 0.55
const JUMP_TO := 1.5

## What the boss is doing now, and for how many seconds.
var action: StringName = &""
var action_time := 0.0
var pose := REST.duplicate()
## The pose the boss was in when a new action began, so the first key eases in from where it really was.
var from_pose := REST.duplicate()
var home_yaw := 0.0
var spin := 0.0
var clock := 0.0
var struck_already := false
## A recoil when it is hit: a shove back and a snap of the head.
var recoil := 0.0
var recoil_velocity := 0.0
var snap := 0.0
var snap_velocity := 0.0
var club: Node3D
var trail: Trail
var helmet: Node3D
var hits_taken := 0

var anger := 0.0:
	set(value):
		anger = value
		tint.set_shader_parameter(&"anger", value)
var glow := 0.0:
	set(value):
		glow = value
		tint.set_shader_parameter(&"glow", value)
var flash := 0.0:
	set(value):
		flash = value
		tint.set_shader_parameter(&"flash", value)
var ward := 0.0:
	set(value):
		ward = value
		tint.set_shader_parameter(&"ward", value)


func _init() -> void:
	outfit = 0
	body_colour = Color(0.42, 0.6, 0.3)
	recolour = 1.0
	scale = Vector3.ONE * SIZE


func _dress() -> void:
	motion.thumb_l = Vector3(-0.3, 1.0, 0.3)
	motion.thumb_r = Vector3(0.3, 1.0, 0.3)
	helmet = Gear.make_horned_helmet()
	add_child(helmet)
	motion.follow(&"DEF-head", helmet)
	# The club is on the right hand bone, so its grip follows the hand wherever the arm goes. The arm bones are stretched
	# along their length and the hand bone inherits that, so the club is given its direction and size in the world.
	club = Gear.make_club()
	mount_r.add_child(club)
	trail = Trail.new()
	add_child(trail)
	reset()


func reset() -> void:
	action = &""
	action_time = 0.0
	pose = REST.duplicate()
	from_pose = REST.duplicate()
	spin = 0.0
	recoil = 0.0
	recoil_velocity = 0.0
	snap = 0.0
	snap_velocity = 0.0
	struck_already = false
	position.y = 0.0
	trail.clear()
	hits_taken = 0
	anger = 0.0
	glow = 0.0
	flash = 0.0
	ward = 0.0
	idle_speed = 0.5
	motion.reset()
	motion.rate = idle_speed
	_apply(REST, 0.0)


## End the action now, wherever it is: the boss settles from its pose into its rest or ready stance.
func release() -> void:
	action = &""
	spin = 0.0
	position.y = 0.0


func is_busy() -> bool:
	return action != &""


## Begin an action. The first key eases in from the pose the boss is in now.
func perform(kind: StringName) -> void:
	from_pose = pose.duplicate()
	action = kind
	action_time = 0.0
	struck_already = false


## Where a cut from `from` lands on the boss's body, in the world: the point toward the cutter, at the next of the
## places a cut aims at.
func hit_point(from: Vector3) -> Vector3:
	var flat := from - global_position
	flat.y = 0.0
	var point: Vector2 = HIT_POINTS[hits_taken % HIT_POINTS.size()]
	return global_position + Vector3(0.0, point.x, 0.0) + flat.normalized() * point.y


## The tip of the club in the world, for the landing and the logs.
func club_tip() -> Vector3:
	return club.get_node("Tip").global_position


## A hit lands: a shove back and a snap of the head.
func take_hit() -> void:
	hits_taken += 1
	recoil_velocity += 1.1
	snap_velocity += 120.0
	motion.blink = 1.0


func step(delta: float) -> void:
	clock += delta
	var target: Dictionary = REST if anger < 0.5 else READY
	if action != &"":
		action_time += delta
		var keys: Array = ACTIONS[action]
		target = _sample(keys, action_time)
		var contact: float = CONTACT.get(action, -1.0)
		if contact >= 0.0 and not struck_already and action_time >= contact:
			struck_already = true
			struck.emit(action, _landing_point())
		if action_time >= (keys[-1][0] as float):
			var done := action
			action = &""
			spin = 0.0
			position.y = 0.0
			finished.emit(done)
	else:
		# Between actions it settles toward a lazy slouch, or a ready crouch once it is angry.
		target = _blend(pose, target, minf(delta * 5.0, 1.0))
	pose = target
	_apply(target, delta)
	_move_body(delta)
	_aim_club()
	var swinging := action == &"sweep" and action_time >= SWEEP_SPIN_FROM and action_time <= SWEEP_SPIN_TO + 0.05
	trail.record(club_tip(), swinging, delta)


## The pose at `t` seconds along a list of keys.
func _sample(keys: Array, t: float) -> Dictionary:
	if t <= 0.0:
		return from_pose.duplicate()
	for i in range(1, keys.size()):
		var a: Array = keys[i - 1]
		var b: Array = keys[i]
		if t <= (b[0] as float):
			var span := (b[0] as float) - (a[0] as float)
			var u := ease(clampf((t - (a[0] as float)) / span, 0.0, 1.0), b[2] as float)
			var start: Dictionary = from_pose if i == 1 else a[1]
			return _blend(start, b[1], u)
	return (keys[-1][1] as Dictionary).duplicate()


func _blend(a: Dictionary, b: Dictionary, u: float) -> Dictionary:
	var out := {}
	for key: StringName in b:
		out[key] = lerp(a[key], b[key], u)
	return out


func _apply(p: Dictionary, delta: float) -> void:
	motion.hand_r = p[&"hr"]
	motion.elbow_r = p[&"er"]
	motion.hand_l = p[&"hl"]
	motion.elbow_l = p[&"el"]
	motion.lean = p[&"lean"]
	motion.pitch = p[&"pitch"] - snap * 0.1 + sin(clock * 0.9) * 1.5
	motion.tilt = p[&"tilt"]
	motion.look_yaw = p[&"look"]
	motion.lid = p[&"lid"] if p[&"lid"] > 0.9 else lerpf(p[&"lid"], maxf(LID_ANGRY, p[&"lid"]), anger)
	motion.wide = p[&"wide"]
	motion.shift = (p[&"shift"] as Vector3) + Vector3(0.0, 0.0, -recoil * 0.12)
	if delta > 0.0:
		recoil_velocity += (-90.0 * recoil - 11.0 * recoil_velocity) * delta
		recoil += recoil_velocity * delta
		snap_velocity += (-90.0 * snap - 11.0 * snap_velocity) * delta
		snap += snap_velocity * delta


## The club's direction and size, set in the world each tick: the grip stays where the hand bone put it.
func _aim_club() -> void:
	var local: Vector3 = pose[&"club"]
	var up := (global_basis.orthonormalized() * local).normalized()
	var reference := Vector3.UP if absf(up.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	var side := reference.cross(up).normalized()
	var forward := up.cross(side)
	var length := CLUB_LENGTH / Gear.CLUB_PROFILE_LENGTH
	club.global_basis = Basis(side, up, forward).scaled(Vector3.ONE * length)


## The spin of a sweep and the arc of a jump: moves the whole boss, not just its bones.
func _move_body(_delta: float) -> void:
	rotation.y = home_yaw
	if action == &"sweep":
		var u := clampf((action_time - SWEEP_SPIN_FROM) / (SWEEP_SPIN_TO - SWEEP_SPIN_FROM), 0.0, 1.0)
		spin = ease(u, -1.4) * TAU
		rotation.y = home_yaw + spin
	elif action == &"jump_slam":
		var u := clampf((action_time - JUMP_FROM) / (JUMP_TO - JUMP_FROM), 0.0, 1.0)
		position.y = sin(u * PI) * JUMP_HEIGHT


## Where the club lands in the world: the foot of its tip on the floor.
func _landing_point() -> Vector3:
	var tip := club_tip()
	return Vector3(tip.x, 0.0, tip.z)
