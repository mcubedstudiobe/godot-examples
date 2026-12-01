class_name Steps
extends RefCounted
## Which personality each baker has at each stage. Stage 0 is the plain chase: every baker aims at the thief. Each later stage
## changes one thing only, the personality value that Chaser.target() reads, and nothing else about the bakers.
##
##   0  plain chase     all three bakers are hunters
##   1  one line        the same chase; the line that picks the target is what the lesson shows
##   2  the hunter      the hunter chases, the other two wait where they stand
##   3  the interceptor the interceptor chases, the other two wait
##   4  the circler     the circler chases, the other two wait
##   5  mix them        the hunter, the interceptor and the circler chase together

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
