class_name RealTime
extends RefCounted
## Real seconds for things that must not be held with the game (the haze, the drifting leaves, the score counter).
##
## A frame's delta is the real time times Engine.time_scale as it stood when the frame began. The scale is set in the middle of
## a frame (a stomp starts its hold in a physics step), so dividing a delta by the scale read in `_process` is wrong on exactly
## the frame the scale changes: it would jump the clock. The scale is read again at the end of every frame instead, which is the
## value the next frame's delta was made with.

static var scale_seen := 1.0
static var wired := false


static func seconds(delta: float) -> float:
	if not wired:
		wired = true
		RenderingServer.frame_post_draw.connect(_note)
	return delta / maxf(scale_seen, 0.001)


static func _note() -> void:
	scale_seen = Engine.time_scale
