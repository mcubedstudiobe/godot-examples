class_name StagedCatch
extends RefCounted
## The rules of a staged capture, with no nodes in them. One random roll decides the throw the moment the capsule settles; the
## margin between the roll and the catch chance becomes a number of wobbles; the pauses between wobbles grow; and the result
## is shown by one of two endings. Everything the player sees after the settle is a schedule read from the numbers below.
##
## Press 0 to 4 in the demo to switch the steps on one by one:
##   0  the plain capture: the result shows on the frame the capsule settles
##   1  the roll is drawn on that frame (the demo shows where it landed on the chance bar)
##   2  the margin becomes 0 to 3 wobbles, with an equal pause before each
##   3  the pauses between the wobbles grow
##   4  two endings: a click and sparkles for a catch, a pop for an escape

enum Stage { PLAIN, ROLL, WOBBLES, GAPS, ENDINGS }
enum Step { GAP, WOBBLE }

## The odds. They are the same in every version, and the demo prints them on screen.
const CATCH_CHANCE := 0.5
## A margin under each of these limits earns one more wobble, so a close call (a margin under all three) earns three.
const WOBBLE_MARGINS: Array[float] = [0.30, 0.16, 0.07]
const WOBBLE_SECONDS := 0.30
## The first pause, and how much longer each pause is than the one before it.
const GAP_SECONDS := 0.35
const GAP_GROWTH := 0.30
## A failure pops open this far through its final wobble, as a share of the wobble.
const POP_AT := 0.5
## Eight fixed seeds, one per throw, so the same throw rolls the same number every time. F1 to F8 pick one in the demo:
## a clear escape, a clear catch, two close catches, a catch and an escape that wobble once and twice, a close escape and a
## catch that wobbles twice.
const SEEDS: Array[int] = [4, 13, 57, 15, 1, 59, 5, 83]

var stage := Stage.ENDINGS
var rng := RandomNumberGenerator.new()
var seed_used := 0
var roll := 0.0
var caught := false
var margin := 0.0
var wobbles := 0


## Seeded from the first fixed seed, so the generator holds the same state in every run before the first throw.
func _init() -> void:
	rng.seed = SEEDS[0]


## A throw starts: the generator is seeded for this throw, and nothing is drawn from it yet.
func begin(seed_value: int) -> void:
	seed_used = seed_value
	rng.seed = seed_value


## The capsule has settled: this is the only place in the whole demo that draws from the generator for a result.
func settle() -> void:
	roll = rng.randf()
	caught = roll < CATCH_CHANCE
	margin = absf(roll - CATCH_CHANCE)
	wobbles = wobbles_for(margin) if stage >= Stage.WOBBLES else 0


## 0 to 3 wobbles: one for every limit the margin is under.
func wobbles_for(close: float) -> int:
	var count := 0
	for limit in WOBBLE_MARGINS:
		if close < limit:
			count += 1
	return count


## How long the pause number `index` lasts (the first is 0). Before step three every pause is the same length.
func gap_seconds(index: int) -> float:
	if stage < Stage.GAPS:
		return GAP_SECONDS
	return GAP_SECONDS + GAP_GROWTH * index


## What happens between the settle and the ending: a pause before every wobble, and, for a catch, one more pause before the
## click. An escape has no pause after its last wobble, because it pops open on that wobble.
func schedule() -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	for i in wobbles:
		steps.append({"kind": Step.GAP, "seconds": gap_seconds(i)})
		steps.append({"kind": Step.WOBBLE, "seconds": WOBBLE_SECONDS})
	if wobbles > 0 and caught:
		steps.append({"kind": Step.GAP, "seconds": gap_seconds(wobbles)})
	return steps


## With the endings written, an escape with wobbles pops open halfway through its last one; with none, it pops at once.
func pops_mid_wobble() -> bool:
	return stage >= Stage.ENDINGS and not caught and wobbles > 0


func staged_endings() -> bool:
	return stage >= Stage.ENDINGS
