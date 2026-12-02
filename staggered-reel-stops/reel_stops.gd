class_name ReelStops
extends RefCounted
## The rules of a reward reveal on three drum wheels, with no nodes in them. The reward is picked the moment the button is pressed,
## before any wheel moves, and every wheel is then planned to land on the symbol that reward needs. What the player sees is the
## plan being acted out. Three steps change how it is acted out:
##
##   0  the plain reveal: all three wheels stop on the same frame, dead, and the treat appears
##   1  offset the stops: each wheel stops a fraction of a second after the one beside it
##   2  land with a bump: each wheel eases a little past its symbol and settles back
##   3  tease the finish: when the first two wheels match, the last wheel keeps spinning and slows gradually under a climbing tone
##
## Every number is a named constant. The only random call in the whole demo that decides anything is the pick in `press()`.

enum Symbol { CUPCAKE, STAR, GIFT }
enum Reward { CUPCAKE, STAR, GIFT, TASTER }
enum Stage { PLAIN, OFFSET, BUMP, TEASE, PICK }

const WHEELS := 3
## Six faces round each drum: each of the three symbols twice, so a resting face is flat enough to read and a wheel that goes
## past its symbol visibly shows the next face coming up behind it.
const FACES := 6
const FACE_ANGLE := TAU / FACES

## What the machine can give today, and how likely each is. Three treats come out of three matching wheels; the taster plate
## (one of each) comes out of three different ones, so a pair that does not match is a different treat, never a miss.
const REWARD_WEIGHTS: Array[float] = [3.0, 2.0, 2.0, 3.0]
## Eight fixed seeds, one per press, so the same press picks the same reward every time. F1 to F8 choose one in the demo:
## a cupcake, a taster plate, a star cookie, a gift, a second cupcake, a second taster plate, a second star and a second gift.
const SEEDS: Array[int] = [13, 2, 1, 5, 17, 4, 3, 10]

## Seconds from the press to the wheels starting to move: the paw has to reach the button.
const PRESS_TO_SPIN := 0.4
## Radians a second at full speed, and the seconds a wheel takes to reach it.
const SPIN_SPEED := 9.0
const RAMP_SECONDS := 0.3
## Seconds after the wheels start to the first stop (and, in the plain version, to every stop).
const FIRST_STOP := 1.3
## Step one: how much later each wheel stops than the one before it.
const STAGGER := 0.45
## Seconds a wheel takes to stop dead, and seconds it takes to come to rest with the bump.
const DEAD_STOP_SECONDS := 0.05
const LAND_SECONDS := 0.42
## Step two: how far past its symbol a wheel eases, in radians, and the seconds it takes to settle back.
const OVERSHOOT := 0.4
const SETTLE_SECONDS := 0.32
## Step three: how long the last wheel keeps spinning at full speed past its usual stop, and how long it then takes to slow to rest.
## `TEASE_POWER` shapes the slowdown: the speed falls as (1 - progress) to this power, so a bigger number slows harder at the start.
const TEASE_HOLD := 0.4
const TEASE_SECONDS := 2.0
const TEASE_POWER := 1.6
## The climbing tone's pitch scale at the start and at the end of the tease.
const TONE_FROM := 1.0
const TONE_TO := 1.5
## Seconds between the last wheel coming to rest and the treat leaving the hatch.
const REVEAL_DELAY := 0.1

var stage := Stage.TEASE
var rng := RandomNumberGenerator.new()
var seed_used := 0
var reward := Reward.CUPCAKE
## The symbol each wheel must show, from the pick.
var symbols: Array[int] = [0, 0, 0]
var teased := false

## Where each wheel rests before the press (an absolute angle, a whole number of faces) and where it will rest after.
var start_angle: Array[float] = [0.0, 0.0, 0.0]
var end_angle: Array[float] = [0.0, 0.0, 0.0]
## Each wheel's plan: its cruising speed, when it starts to brake, how long braking takes, the shape of the braking, the overshoot.
var cruise: Array[float] = [0.0, 0.0, 0.0]
var brake_at: Array[float] = [0.0, 0.0, 0.0]
var brake_seconds: Array[float] = [0.0, 0.0, 0.0]
var brake_power: Array[float] = [2.0, 2.0, 2.0]
var bump: Array[float] = [0.0, 0.0, 0.0]
## The second each wheel first reaches its symbol (the end of braking), and the second it is completely still.
var stop_at: Array[float] = [0.0, 0.0, 0.0]
var rest_at: Array[float] = [0.0, 0.0, 0.0]


## The symbols each reward needs on the three wheels. A treat is three of a kind; the taster plate is one of each.
static func symbols_for(r: Reward) -> Array[int]:
	match r:
		Reward.CUPCAKE:
			return [Symbol.CUPCAKE, Symbol.CUPCAKE, Symbol.CUPCAKE]
		Reward.STAR:
			return [Symbol.STAR, Symbol.STAR, Symbol.STAR]
		Reward.GIFT:
			return [Symbol.GIFT, Symbol.GIFT, Symbol.GIFT]
	return [Symbol.CUPCAKE, Symbol.STAR, Symbol.GIFT]


## The symbol on face number `face` of a drum.
static func symbol_of_face(face: int) -> int:
	return posmod(face, 3)


## The button is pressed. This is the only place anything is picked: one seeded draw from the reward table, before any wheel moves.
## Everything after it is a plan read from the pick and from where the wheels rest.
func press(seed_value: int, rests: Array[float]) -> void:
	seed_used = seed_value
	rng.seed = seed_value
	reward = rng.rand_weighted(PackedFloat32Array(REWARD_WEIGHTS)) as Reward
	symbols = symbols_for(reward)
	start_angle = rests.duplicate()
	_plan()


## True when the first two wheels match and the last wheel gets the tease (step three).
func tease_applies() -> bool:
	return stage >= Stage.TEASE and symbols[0] == symbols[1]


func _plan() -> void:
	teased = tease_applies()
	for i in WHEELS:
		var stop := FIRST_STOP + (STAGGER * i if stage >= Stage.OFFSET else 0.0)
		var braking := LAND_SECONDS if stage >= Stage.BUMP else DEAD_STOP_SECONDS
		var power := 2.0
		var begin := stop - braking
		if teased and i == WHEELS - 1:
			braking = TEASE_SECONDS
			power = TEASE_POWER
			begin += TEASE_HOLD
			stop = begin + braking
		var over := OVERSHOOT if stage >= Stage.BUMP else 0.0
		# The wheel runs at constant speed from the end of its ramp to the start of braking, then brakes over `braking` seconds,
		# covering cruise * braking / (power + 1) in that time. Together that is the whole turn the wheel makes, which must end on
		# the symbol: so its cruising speed is whatever makes the turn fit, as close to SPIN_SPEED as a whole number of turns allows.
		var span := begin - RAMP_SECONDS * 0.5 + braking / (power + 1.0)
		var best_speed := 0.0
		var best_end := 0.0
		for face in 2:
			var target_face := _target_face(symbols[i], face)
			var target := target_face * FACE_ANGLE
			var base := target + over - start_angle[i]
			base = fposmod(base, TAU)
			for turns in range(0, 6):
				var speed := (base + TAU * turns) / span
				if best_speed == 0.0 or absf(speed - SPIN_SPEED) < absf(best_speed - SPIN_SPEED):
					best_speed = speed
					best_end = start_angle[i] + base + TAU * turns - over
		cruise[i] = best_speed
		end_angle[i] = best_end
		brake_at[i] = begin
		brake_seconds[i] = braking
		brake_power[i] = power
		bump[i] = over
		stop_at[i] = stop
		rest_at[i] = stop + (SETTLE_SECONDS if over > 0.0 else 0.0)


## The two faces of a drum that carry `symbol`, as the number of faces of its turn: face 0 or 1 of the pair.
func _target_face(symbol: int, which: int) -> int:
	return symbol + 3 * which


## The wheel's angle `t` seconds after the wheels start moving: the ramp up, the cruise, the braking and the settle.
func angle(wheel: int, t: float) -> float:
	var v := cruise[wheel]
	var start := start_angle[wheel]
	if t <= 0.0:
		return start
	if t < RAMP_SECONDS:
		return start + v * t * t / (2.0 * RAMP_SECONDS)
	var begin := brake_at[wheel]
	if t <= begin:
		return start + v * (t - RAMP_SECONDS * 0.5)
	var cruised := start + v * (begin - RAMP_SECONDS * 0.5)
	var braking := brake_seconds[wheel]
	var power := brake_power[wheel]
	var travel := v * braking / (power + 1.0)
	if t < begin + braking:
		var progress := (t - begin) / braking
		return cruised + travel * (1.0 - pow(1.0 - progress, power + 1.0))
	var peak := end_angle[wheel] + bump[wheel]
	if bump[wheel] > 0.0 and t < stop_at[wheel] + SETTLE_SECONDS:
		var along := (t - stop_at[wheel]) / SETTLE_SECONDS
		return end_angle[wheel] + bump[wheel] * (0.5 + 0.5 * cos(along * PI))
	return end_angle[wheel] if bump[wheel] > 0.0 else peak


## The wheel's angular speed in radians a second.
func speed(wheel: int, t: float) -> float:
	const EPS := 0.002
	return (angle(wheel, t + EPS) - angle(wheel, t - EPS)) / (2.0 * EPS)


## The second the last wheel is completely still.
func finished_at() -> float:
	return rest_at.max()


## The climbing tone: 0 to 1 through the tease, or -1 when it is not playing. It starts when the second wheel stops, which is the
## moment the player can see the first two match, and ends when the last wheel reaches its symbol.
func tone_progress(t: float) -> float:
	if not teased:
		return -1.0
	var from := stop_at[1]
	var to := stop_at[2]
	if t < from or t > to:
		return -1.0
	return (t - from) / (to - from)


func tone_pitch(t: float) -> float:
	var p := tone_progress(t)
	return TONE_FROM if p < 0.0 else lerpf(TONE_FROM, TONE_TO, p)
