class_name Juice
extends RefCounted
## Which of the five steps are switched on. Every step is its own flag, so any mix can run and a
## stage is only a preset. JuicyButton reads these when it reacts.

## Step zero: a plain Button that grows on hover, with the pivot left where Godot puts it
## (the top-left corner). The grow itself is a plain ease, not the elastic of step two.
static var grow := false
## Step one: pivot_offset = size / 2, so a scale animation grows from the centre.
static var pivot := false
## Step two: the hover grow is an elastic tween that overshoots and wobbles into place.
static var elastic := false
## Step three: a quick squash on press and a bounce on release.
static var squash := false
## Step four: a quiet tick on hover and a click on press, each with a random pitch.
static var sound := false
## Step five: focus does what hover does, so a gamepad gets the same response.
static var focus := false
## The plush behind the menu looks at, and reacts to, the buttons.
static var plush := false

const STAGE_COUNT := 6


## The presets behind the keys 0 to 5. Stage 0 is a plain menu that does nothing; each stage adds
## one step to the one before it. Stage 1 starts with the pivot still in the corner (press C to
## centre it): that is the mistake step one fixes.
static func set_stage(stage: int) -> void:
	grow = stage >= 1
	pivot = stage >= 2
	elastic = stage >= 2
	squash = stage >= 3
	sound = stage >= 4
	focus = stage >= 5
	plush = stage >= 1
