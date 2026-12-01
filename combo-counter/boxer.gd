class_name Boxer
extends Plush
## The boxer: gloves up in a guard, and every Space press throws the next punch with the next glove, one glove after
## the other. A punch is a wind-up, a reach to the sparring partner, a short hold and a return to the guard. The
## gloves are on the hand bones, so each one goes wherever its hand goes. The hit lands when the glove arrives.

## A glove has reached the partner: which one, and where in the world.
signal landed(side: StringName, point: Vector3)

const GUARD := {&"L": Vector3(0.4, 0.52, 0.26), &"R": Vector3(-0.4, 0.52, 0.26)}
const ELBOW := {&"L": Vector3(0.6, -1.0, -0.5), &"R": Vector3(-0.6, -1.0, -0.5)}
## Seconds of a punch: the wind-up, the reach (the hit lands at its end), the hold on the partner and the return.
const WIND_SECONDS := 0.06
const REACH_SECONDS := 0.07
const HOLD_SECONDS := 0.04
const RETURN_SECONDS := 0.2
## How far back the glove is drawn in the wind-up, how far the body lunges, and how deep into the partner the
## glove's wrist is aimed (the glove is long, so this is where its fist ends up).
const WIND_BACK := Vector3(-0.1, 0.05, -0.14)
const LUNGE := 0.2
const FIST_REACH := 0.26
## The heights on the partner each punch aims at, in turn: head, head, body, head.
const AIM_HEIGHTS := [0.95, 0.88, 0.72, 0.92]
const HIPS_TWIST_DEGREES := 14.0

var partner: Partner
var punches := {&"L": -1.0, &"R": -1.0}
var aims := {&"L": Vector3.ZERO, &"R": Vector3.ZERO}
var thrown := 0
## How far the boxer has stepped in after the partner, in metres.
var follow := 0.0
var slump := 0.0
var slump_goal := 0.0
var clock := 0.0


func _init() -> void:
	outfit = 0
	glove_colour = Color("#d9232c")
	cuff_colour = Color("#f6f1e6")


func _dress() -> void:
	motion.thumb_l = Vector3(-0.3, 1.0, 0.3)
	motion.thumb_r = Vector3(0.3, 1.0, 0.3)
	motion.lid = 0.1
	var band := Gear.make_headband()
	add_child(band)
	motion.follow(&"DEF-head", band)
	var trunks := Gear.make_trunks(Color("#d9232c"), Color("#f6f1e6"), false)
	add_child(trunks)
	motion.follow(&"DEF-hips", trunks)


func reset() -> void:
	punches = {&"L": -1.0, &"R": -1.0}
	thrown = 0
	follow = 0.0
	slump = 0.0
	slump_goal = 0.0
	motion.reset()
	motion.lid = 0.1


## Space: throw the next punch with the glove that is free (the other one if the next is still out).
func punch() -> void:
	var side: StringName = &"L" if thrown % 2 == 0 else &"R"
	var other: StringName = &"R" if side == &"L" else &"L"
	if punches[side] >= 0.0:
		side = other
	if punches[side] >= 0.0 or partner == null:
		return
	slump_goal = 0.0
	punches[side] = 0.0
	aims[side] = partner.hit_point(global_position, AIM_HEIGHTS[thrown % AIM_HEIGHTS.size()])
	thrown += 1


## The combo is over and the number is gone: the boxer's shoulders drop and its head hangs.
func deflate() -> void:
	slump_goal = 1.0


func step(delta: float) -> void:
	clock += delta
	slump = move_toward(slump, slump_goal, delta * 1.6)
	var lunge := Vector3.ZERO
	var twist := 0.0
	var hands := {}
	var contact := WIND_SECONDS + REACH_SECONDS
	var end := contact + HOLD_SECONDS + RETURN_SECONDS
	for side: StringName in [&"L", &"R"]:
		var sign := 1.0 if side == &"L" else -1.0
		var guard: Vector3 = GUARD[side] + Vector3(0.0, -0.18 * slump, -0.06 * slump)
		guard += Vector3(sin(clock * 3.1 + 1.7 * (1.0 - sign)) * 0.012, sin(clock * 2.3 + 2.4 * (1.0 - sign)) * 0.014, 0.0)
		var hand := guard
		var out := 0.0
		var t: float = punches[side]
		if t >= 0.0:
			var before := t
			t += delta
			var aim := to_local(aims[side])
			aim -= _fist_direction(aim, side) * FIST_REACH
			var windup := guard + Vector3(WIND_BACK.x * sign, WIND_BACK.y, WIND_BACK.z)
			if t < WIND_SECONDS:
				hand = guard.lerp(windup, ease(t / WIND_SECONDS, -2.0))
			elif t < contact:
				var along := (t - WIND_SECONDS) / REACH_SECONDS
				hand = windup.lerp(aim, ease(along, 0.45))
				out = along
			elif t < contact + HOLD_SECONDS:
				hand = aim
				out = 1.0
			elif t < end:
				var back := (t - contact - HOLD_SECONDS) / RETURN_SECONDS
				hand = aim.lerp(guard, ease(back, -1.6))
				out = 1.0 - back
			if before < contact and t >= contact:
				landed.emit(side, aims[side])
			punches[side] = t if t < end else -1.0
		hands[side] = hand
		twist += sign * HIPS_TWIST_DEGREES * out
		lunge += _toward_partner() * LUNGE * out * 0.5
	motion.hand_l = hands[&"L"]
	motion.hand_r = hands[&"R"]
	motion.elbow_l = ELBOW[&"L"]
	motion.elbow_r = ELBOW[&"R"]
	motion.twist = twist
	motion.shift = lunge + _toward_partner() * follow + Vector3(0.0, -0.03 * slump, 0.0)
	motion.pitch = 14.0 * slump
	motion.lean = 6.0 * slump
	motion.lid = lerpf(0.1, 0.4, slump)
	motion.breath_depth = lerpf(1.0, 2.6, slump)
	motion.tilt = sin(clock * 1.3) * 2.0 * slump


## The way to the partner along the floor, in the boxer's own space.
func _toward_partner() -> Vector3:
	if partner == null:
		return Vector3.ZERO
	var toward := to_local(partner.global_position)
	toward.y = 0.0
	return toward.normalized()


## The direction a punch travels, from the shoulder on this side toward the point, in the boxer's own space.
func _fist_direction(point: Vector3, side: StringName) -> Vector3:
	var shoulder := Vector3(0.41 if side == &"L" else -0.41, 0.65, 0.0)
	return (point - shoulder).normalized()
