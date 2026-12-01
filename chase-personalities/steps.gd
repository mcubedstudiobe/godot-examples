class_name Steps
extends RefCounted
## What each stage sets out: which personality each baker has, and where the thief and the bakers begin. The chase itself is
## the same at every stage; each stage changes the personality value that Chaser.target() reads, and begins the cast where
## that stage's idea shows best.
##
##   0  plain chase     all three bakers are hunters, bunched together, and the thief runs at them and sidesteps
##   1  one line        the same chase; the line that picks the target is what the lesson shows
##   2  the hunter      the hunter chases, the other two are off the field
##   3  the interceptor the interceptor chases, the other two are off the field
##   4  the circler     the circler chases, the other two are off the field
##   5  mix them        the hunter behind, the interceptor ahead and the circler to the side

## The bakers, in order: the hunter, the interceptor and the circler.
const HUNTER := 0
const INTERCEPTOR := 1
const CIRCLER := 2


static func personalities(stage: int) -> Array[Chaser.Personality]:
	var plain: Array[Chaser.Personality] = [Chaser.Personality.HUNTER, Chaser.Personality.HUNTER, Chaser.Personality.HUNTER]
	var mixed: Array[Chaser.Personality] = [Chaser.Personality.HUNTER, Chaser.Personality.INTERCEPTOR, Chaser.Personality.CIRCLER]
	var waiting := Chaser.Personality.WAIT
	match stage:
		2:
			return [Chaser.Personality.HUNTER, waiting, waiting]
		3:
			return [waiting, Chaser.Personality.INTERCEPTOR, waiting]
		4:
			return [waiting, waiting, Chaser.Personality.CIRCLER]
		5:
			return mixed
		_:
			return plain


## Where the thief begins. Every stage keeps the cast within a few metres, so the plushes stay large in the frame.
static func thief_start(stage: int) -> Vector3:
	match stage:
		2:
			return Vector3(2.0, 0.0, 3.4)
		3:
			return Vector3(-3.4, 0.0, 1.6)
		4:
			return Vector3(-1.5, 0.0, 1.8)
		5:
			return Vector3(-1.0, 0.0, 3.4)
		_:
			return Vector3(1.4, 0.0, 3.4)


## Where the three bakers begin, hunter first.
static func baker_starts(stage: int) -> Array[Vector3]:
	match stage:
		2:
			return [Vector3(-2.6, 0.0, 2.8), Vector3(-6.9, 0.0, 3.2), Vector3(-6.2, 0.0, 3.6)]
		3:
			return [Vector3(-6.2, 0.0, 2.8), Vector3(1.4, 0.0, -3.2), Vector3(-6.2, 0.0, 3.6)]
		4:
			return [Vector3(-6.2, 0.0, 2.8), Vector3(-6.9, 0.0, 3.2), Vector3(-3.6, 0.0, 4.6)]
		5:
			return [Vector3(-2.9, 0.0, 4.0), Vector3(3.2, 0.0, 3.0), Vector3(1.2, 0.0, 1.0)]
		_:
			return [Vector3(-3.0, 0.0, 2.6), Vector3(-3.7, 0.0, 3.0), Vector3(-3.0, 0.0, 3.4)]


## Where each baker's ring point begins, in radians.
static func ring_starts(stage: int) -> Array[float]:
	match stage:
		5:
			return [0.0, 0.0, -2.2]
		_:
			return [0.0, 2.1, 0.3]
