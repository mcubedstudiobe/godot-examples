class_name RubberBand
extends RefCounted
## The invisible rope. Every racer drives along the same looped path, and each rival's top speed is nudged by how far it is from
## the player along that path: a rival behind gets a small boost, a rival ahead loses a little. Each step of the lesson adds one
## more thing on top of the one before. Press 0 for the plain race, then 1 to 4.
##
##   PLAIN      no rope: every racer holds its own pace and the field spreads out
##   PROGRESS   compare progress, not position: how far along the path each rival is, set against the player
##   STRETCH    a rival behind gets a bonus to top speed and a rival ahead loses some, in proportion to the gap
##   CAP        the bonus is clamped to a few percent, so the player never senses it
##   SMOOTH     speed changes blend over about two seconds, and the rope is cut inside the finish zone
enum Step { PLAIN, PROGRESS, STRETCH, CAP, SMOOTH }

## Bonus per metre of gap: a rival 1 m behind gets 5 % more top speed.
const BONUS_PER_METRE := 0.05
## The most the rope may add or take away.
const BONUS_CAP := 0.05
## A speed change settles in about this many seconds.
const SMOOTH_SECONDS := 2.0
## Inside this many metres of the finish line the rope is let go.
const FINISH_ZONE_METRES := 15.0
## A blend closes about 95 % of its distance after this many time constants, so SMOOTH_SECONDS is divided by it.
const SETTLE_TIME_CONSTANTS := 3.0


## How far a rival is behind the player along the path, in metres (negative when it is ahead). The path is a loop, so a
## `progress` that has wrapped round still gives the short way.
static func progress_gap(player_progress: float, rival_progress: float, lap: float) -> float:
	return wrapf(player_progress - rival_progress, -lap * 0.5, lap * 0.5)


## The bonus the rope wants a rival to have, as a fraction of its own pace.
static func target_bonus(gap: float, step: Step, metres_left: float) -> float:
	if step < Step.STRETCH:
		return 0.0
	var bonus := gap * BONUS_PER_METRE
	if step >= Step.CAP:
		bonus = clampf(bonus, -BONUS_CAP, BONUS_CAP)
	if step >= Step.SMOOTH and metres_left < FINISH_ZONE_METRES:
		bonus = 0.0
	return bonus


## The bonus the rival really drives with this tick. Before the last step it is the target at once.
static func blend(current: float, target: float, delta: float, step: Step) -> float:
	if step < Step.SMOOTH:
		return target
	return lerpf(current, target, 1.0 - exp(-delta * SETTLE_TIME_CONSTANTS / SMOOTH_SECONDS))
