class_name Mining
extends Node
## The lesson. Holding the mine button for one second breaks a rock. In the plain version nothing happens for that second and
## the rock is simply gone. Each step below adds one thing on top of the one before, and the mine still takes the same second.
##
##   FRACTURES  the rock's shader takes `progress` (0 to 1) and draws fractures that deepen as it climbs
##   DEBRIS     the second is split into STEPS steps, and each step throws a few chips off the rock
##   PITCH      each step's tap of the pick lands a little higher in pitch than the last
##   FINISH     the last step is a burst: the rock bursts, a nugget drops out and slides to the player
##
## mine.gd is the mine: the scene, the plush, the rock and the sounds. It asks this node for the numbers and listens to its signals.

enum Step { PLAIN, FRACTURES, DEBRIS, PITCH, FINISH }

## How long the button is held to break one rock, in seconds, and how many steps that second is split into.
const MINE_SECONDS := 1.0
const STEPS := 5
## How many chips each step throws, and how many the final burst does.
const CHIPS_PER_STEP := 4
const BURST_CHIPS := 26
## How far each step's tap rises above the one before, in semitones.
const PITCH_SEMITONES := 2.0
## How fast the progress falls back if the button is let go early, per second.
const FALL_BACK := 2.5

signal stepped(index: int, pitch: float)
signal broke

var step: Step = Step.FINISH
## Seconds the button has been held on this rock, and the progress (0 to 1) it makes.
var held := 0.0
var progress := 0.0
var steps_done := 0
var mining := false


## How many of the second's steps have been reached at this progress. The last step is reached at exactly 1.
static func steps_at(value: float) -> int:
	return mini(int(floor(value * STEPS + 0.0001)), STEPS)


## The pitch of step `index` (1 for the first tap): the first tap is at the sound's own pitch, and each later one is
## PITCH_SEMITONES higher than the one before.
static func pitch_at(index: int) -> float:
	return pow(2.0, PITCH_SEMITONES * float(index - 1) / 12.0)


func reset() -> void:
	held = 0.0
	progress = 0.0
	steps_done = 0
	mining = false


## Run one tick. `pressed` is whether the mine button is down. The rock breaks the moment `held` reaches MINE_SECONDS.
func update(delta: float, pressed: bool) -> void:
	if pressed:
		mining = true
		held = minf(held + delta, MINE_SECONDS)
		progress = held / MINE_SECONDS
		while steps_done < steps_at(progress):
			steps_done += 1
			var pitch := pitch_at(steps_done) if step >= Step.PITCH else 1.0
			stepped.emit(steps_done, pitch)
		if held >= MINE_SECONDS - 0.00001:
			progress = 1.0
			mining = false
			broke.emit()
	elif mining:
		# Let go early: the fractures heal as the progress falls back.
		held = maxf(held - delta * FALL_BACK * MINE_SECONDS, 0.0)
		progress = held / MINE_SECONDS
		steps_done = mini(steps_done, steps_at(progress))
		if held <= 0.0:
			mining = false
