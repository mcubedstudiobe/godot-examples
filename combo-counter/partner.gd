class_name Partner
extends Plush
## The sparring partner, in a padded suit and a head guard. It never dances: it keeps a guard up, flinches on every
## punch, staggers back a little more as the streak grows, gets dazed (a wobbly head, drooping lids, a guard that
## sinks), and when the streak ends it gets a breather and looks smug.

## How far from its middle a punch lands on its body, in metres.
const BODY_RADIUS := 0.44
const GUARD_UP := {&"L": Vector3(0.3, 0.55, 0.3), &"R": Vector3(-0.34, 0.55, 0.28)}
const GUARD_LOW := {&"L": Vector3(0.52, 0.32, 0.12), &"R": Vector3(-0.52, 0.32, 0.12)}
const HIPS := {&"L": Vector3(0.62, 0.36, 0.02), &"R": Vector3(-0.62, 0.36, 0.02)}
const ELBOW := {&"L": Vector3(0.6, -1.0, -0.5), &"R": Vector3(-0.6, -1.0, -0.5)}
const ELBOW_OUT := {&"L": Vector3(1.0, -0.2, -0.5), &"R": Vector3(-1.0, -0.2, -0.5)}
## The flinch: a shove away from the boxer (metres per second) and a snap of the head back (degrees per second).
const FLINCH_SHOVE := 1.5
const FLINCH_SNAP := 160.0
## A stagger every this many hits: a bigger shove and a sway to the side.
const STAGGER_EVERY := 5
const STAGGER_SHOVE := 2.4
const STAGGER_SWAY := 220.0
## How far back it is pushed for each hit of the streak, and the most it gives.
const PUSH_PER_HIT := 0.016
const PUSH_MAX := 0.16
## The streak count where it starts to look dazed, and where it is fully dazed.
const DAZE_FROM := 5
const DAZE_FULL := 18
## A streak ends this long after the last hit.
const STREAK_GAP_SECONDS := 2.4
const SPRING := 90.0
const DAMPING := 12.0

var attacker: Node3D
var streak := 0
var since_hit := 0.0
var daze := 0.0
var smug := 0.0
var smug_goal := 0.0
var push := 0.0
var push_velocity := 0.0
var snap := 0.0
var snap_velocity := 0.0
var sway := 0.0
var sway_velocity := 0.0
var clock := 0.0


func _init() -> void:
	outfit = 1
	glove_colour = Color("#ffc233")
	cuff_colour = Color("#f6f1e6")


func _dress() -> void:
	motion.thumb_l = Vector3(-0.3, 1.0, 0.3)
	motion.thumb_r = Vector3(0.3, 1.0, 0.3)
	var guard := Gear.make_head_guard()
	add_child(guard)
	motion.follow(&"DEF-head", guard)
	var shorts := Gear.make_trunks(Color("#f09a2a"), Color("#25262e"), true)
	add_child(shorts)
	motion.follow(&"DEF-hips", shorts)


func reset() -> void:
	streak = 0
	since_hit = 0.0
	daze = 0.0
	smug = 0.0
	smug_goal = 0.0
	push = 0.0
	push_velocity = 0.0
	snap = 0.0
	snap_velocity = 0.0
	sway = 0.0
	sway_velocity = 0.0
	motion.reset()


## Where a punch from `from` lands on the partner's body, at this height, in the world.
func hit_point(from: Vector3, height: float) -> Vector3:
	var flat := from - global_position
	flat.y = 0.0
	return global_position + Vector3(0.0, height, 0.0) + flat.normalized() * BODY_RADIUS


## A punch has landed: flinch, and count it into the streak.
func take_hit() -> void:
	streak += 1
	since_hit = 0.0
	smug_goal = 0.0
	push_velocity += FLINCH_SHOVE
	snap_velocity += FLINCH_SNAP
	motion.blink = 1.0
	if streak % STAGGER_EVERY == 0:
		push_velocity += STAGGER_SHOVE
		sway_velocity += STAGGER_SWAY * (1.0 if (streak / STAGGER_EVERY) % 2 == 0 else -1.0)


## The number is gone: the partner gets a breather, and looks smug.
func breather() -> void:
	streak = 0
	smug_goal = 1.0


func step(delta: float) -> void:
	clock += delta
	since_hit += delta
	if since_hit > STREAK_GAP_SECONDS and streak > 0:
		streak = 0
	var daze_goal := clampf(float(streak - DAZE_FROM) / float(DAZE_FULL - DAZE_FROM), 0.0, 1.0)
	daze = move_toward(daze, daze_goal, delta * (0.9 if daze_goal > daze else 0.7))
	smug = move_toward(smug, smug_goal, delta * 2.0)
	var calm := 1.0 - smug
	# Springs: the push away from the boxer, the head's snap back and the sway to the side.
	var goal := minf(float(streak) * PUSH_PER_HIT, PUSH_MAX)
	push_velocity += (-SPRING * (push - goal) - DAMPING * push_velocity) * delta
	push += push_velocity * delta
	snap_velocity += (-SPRING * snap - DAMPING * snap_velocity) * delta
	snap += snap_velocity * delta
	sway_velocity += (-SPRING * 0.6 * sway - DAMPING * 0.7 * sway_velocity) * delta
	sway += sway_velocity * delta
	var away := Vector3.ZERO
	if attacker != null:
		away = -to_local(attacker.global_position)
		away.y = 0.0
		away = away.normalized()
	motion.shift = away * push + Vector3(0.0, -0.02 * daze, 0.0)
	# The guard sinks as it gets dazed; after the break it drops to its hips.
	for side: StringName in [&"L", &"R"]:
		var guard: Vector3 = (GUARD_UP[side] as Vector3).lerp(GUARD_LOW[side], daze)
		guard += Vector3(sin(clock * 2.7 + (0.0 if side == &"L" else 1.9)) * 0.014 * (1.0 + 2.0 * daze), sin(clock * 3.3) * 0.016, 0.0)
		guard = guard.lerp(HIPS[side], smug)
		var pole: Vector3 = (ELBOW[side] as Vector3).lerp(ELBOW_OUT[side], smug)
		if side == &"L":
			motion.hand_l = guard
			motion.elbow_l = pole
		else:
			motion.hand_r = guard
			motion.elbow_r = pole
	# The head: a snap back on each punch, a wobble and a nod when dazed, chin up and tilted when smug.
	motion.pitch = -snap * 0.1 + 7.0 * daze * calm - 9.0 * smug
	motion.tilt = (sin(clock * 2.1) * 13.0 * daze + sway * 0.06) * calm + 7.0 * smug
	motion.look_yaw = (sin(clock * 1.5 + 1.0) * 9.0 * daze) * calm - 6.0 * smug
	motion.lean = -2.0 * smug + 3.0 * daze
	motion.lid = lerpf(0.04 + 0.5 * daze, 0.52, smug)
	motion.wide = 0.0
	motion.breath_depth = lerpf(1.0 + daze, 2.8, smug)
