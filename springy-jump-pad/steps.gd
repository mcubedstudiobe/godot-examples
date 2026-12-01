class_name Steps
extends RefCounted
## Which of the five touches are on. Stage 0 is the plain pad: the plush lands, leaves on the same launch velocity and
## nothing else happens. Each stage keeps everything below it.

var sink := false ## 1, load the spring: the pad sinks under the landing
var jiggle := false ## 2, fire it: the pad snaps past its rest height and jiggles back
var shape := false ## 3, shape the player: squashed on the pad, stretched at take-off
var arc := false ## 4, one launch velocity: gravity draws the arc, and a trail of sparks shows the real positions
var finish := false ## 5, dust, a ripple across the skin, the sounds, and the ta-da


static func for_stage(stage: int) -> Steps:
	var steps := Steps.new()
	steps.sink = stage >= 1
	steps.jiggle = stage >= 2
	steps.shape = stage >= 3
	steps.arc = stage >= 4
	steps.finish = stage >= 5
	return steps
