class_name Draw
extends Node
## The lesson. Drawing a bow, given some tension, in four steps. Press 0 for the plain version (a click fires an arrow at one fixed
## speed), then 1 to 4 to turn each step on, each on top of the one before. Every knob is a named constant here and every random
## number is seeded.
##
##   step 1  DRAW     holding the button raises `draw` from 0 to 1; the meter and the string follow it. One value drives everything
##   step 2  TIGHTEN  the camera's field of view narrows a few degrees with `draw`, so the target fills more of the screen
##   step 3  GROAN    a wooden groan loops while the string is held, and its pitch and volume follow `draw`
##   step 4  RELEASE  a few frames of hit-stop, a camera kick, and the arrow leaves faster the longer the draw was held
##
## The plain version (step 0) never touches `draw`: the click fires an arrow at ARROW_SPEED_FIXED, and nothing else changes.

## The string was let go and the hit-stop (if any) is over: the arrow leaves now, at this speed, from this draw.
signal loosed(draw_at_release: float, speed: float)
signal hold_started(frames: int)
signal hold_ended

enum Step { PLAIN, DRAW, TIGHTEN, GROAN, RELEASE }

const GROAN_SOUND := preload("res://sounds/groan.wav")
const THWIP_SOUND := preload("res://sounds/thwip.wav")

## Step one: seconds to draw from nothing to full, and seconds the draw takes to ease back to nothing after the release.
const DRAW_SECONDS := 1.4
const RELAX_SECONDS := 0.3
## Step two: how many degrees the field of view narrows at full draw.
const FOV_TIGHTEN_DEGREES := 6.0
## Step three: the groan's pitch_scale and volume at no draw and at full draw.
const GROAN_PITCH_SLACK := 0.72
const GROAN_PITCH_FULL := 1.5
const GROAN_DB_SLACK := -30.0
const GROAN_DB_FULL := -12.0
## Step four: the hit-stop is this many frames at this share of normal speed, then the camera is kicked back this many metres and
## tipped up this many degrees at full draw (a shorter draw kicks less), and settles over KICK_SECONDS.
const HIT_STOP_FRAMES := 4
const HIT_STOP_SCALE := 0.03
const KICK_METRES := 0.16
const KICK_DEGREES := 1.6
const KICK_PEAK_SECONDS := 0.05
const KICK_SECONDS := 0.5
## The arrow's launch speed, in metres a second: one fixed speed without step four, and from a slack string to a full draw with it.
const ARROW_SPEED_FIXED := 11.0
const ARROW_SPEED_SLACK := 6.0
const ARROW_SPEED_FULL := 14.0
const THWIP_DB := -6.0

@export var step: Step = Step.RELEASE

var camera: Camera3D
## The camera's transform and field of view before any of this lesson touches them; the range sets them.
var camera_rest := Transform3D.IDENTITY
var fov_rest := 40.0
## 0 to 1: how far the string is drawn. Everything below reads it.
var draw := 0.0
var holding := false
## The draw the string was let go at, and how long the kick has been running (negative: no kick).
var draw_at_release := 0.0
var kick_clock := -1.0
var kick_amount := 0.0
var kick_back := 0.0
var kick_up := 0.0
## Frames of the hit-stop still to run, and the draw waiting to be loosed when it ends.
var hold_left := 0
var loose_pending := false
var groan_player := AudioStreamPlayer.new()
var thwip_player := AudioStreamPlayer.new()


func _ready() -> void:
	var groan: AudioStreamWAV = GROAN_SOUND.duplicate()
	groan.loop_mode = AudioStreamWAV.LOOP_FORWARD
	groan.loop_begin = 0
	groan.loop_end = int(groan.get_length() * groan.mix_rate)
	groan_player.stream = groan
	add_child(groan_player)
	thwip_player.stream = THWIP_SOUND
	thwip_player.volume_db = THWIP_DB
	thwip_player.max_polyphony = 3
	add_child(thwip_player)


## Everything back to the start: no draw, no hold, no kick, normal time.
func reset() -> void:
	draw = 0.0
	holding = false
	hold_left = 0
	loose_pending = false
	kick_clock = -1.0
	kick_back = 0.0
	kick_up = 0.0
	Engine.time_scale = 1.0
	groan_player.stop()
	if camera != null:
		camera.global_transform = camera_rest
		camera.fov = fov_rest


## The button went down.
func press() -> void:
	holding = true
	draw = 0.0


## The button came up. Step four holds the game for a few frames first; the arrow leaves when the hold is over.
func release() -> void:
	if not holding:
		return
	holding = false
	draw_at_release = draw
	groan_player.stop()
	if step >= Step.RELEASE:
		loose_pending = true
		hold(HIT_STOP_FRAMES)
	else:
		_loose()


func _process(delta: float) -> void:
	# Step one: the button raises the draw, and it eases back after the release.
	if step >= Step.DRAW and holding:
		draw = move_toward(draw, 1.0, delta / DRAW_SECONDS)
	elif not loose_pending:
		draw = move_toward(draw, 0.0, delta / RELAX_SECONDS)
	# Step two: the field of view tightens with the draw.
	if camera != null:
		camera.fov = fov_rest - FOV_TIGHTEN_DEGREES * draw if step >= Step.TIGHTEN else fov_rest
	# Step three: the groan's pitch and volume follow the draw.
	if step >= Step.GROAN and holding:
		groan_player.pitch_scale = lerpf(GROAN_PITCH_SLACK, GROAN_PITCH_FULL, draw)
		groan_player.volume_db = lerpf(GROAN_DB_SLACK, GROAN_DB_FULL, draw)
		if not groan_player.playing:
			groan_player.play()
	_kick(delta)
	_count_hold()


## Step four: kick the camera. A quick shove back and up that peaks in a few frames and settles smoothly.
func _kick(delta: float) -> void:
	if kick_clock < 0.0:
		return
	kick_clock += delta
	var t := kick_clock / KICK_PEAK_SECONDS
	var shape := t * exp(1.0 - t) if kick_clock < KICK_SECONDS else 0.0
	kick_back = KICK_METRES * kick_amount * shape
	kick_up = KICK_DEGREES * kick_amount * shape
	if kick_clock >= KICK_SECONDS:
		kick_clock = -1.0
		kick_back = 0.0
		kick_up = 0.0
	if camera != null:
		camera.global_transform = camera_rest.translated_local(Vector3(0.0, 0.0, kick_back)).rotated_local(Vector3.RIGHT, deg_to_rad(kick_up))


## Step four's hit-stop: hold the game for a few frames. The frames are counted in `_process`, which a paused tree does not run, so
## a pause in the middle of a hold waits for it and never skips it.
func hold(frames: int) -> void:
	hold_left = frames
	Engine.time_scale = HIT_STOP_SCALE
	hold_started.emit(frames)


func _count_hold() -> void:
	if hold_left <= 0:
		return
	hold_left -= 1
	if hold_left == 0:
		Engine.time_scale = 1.0
		hold_ended.emit()
		if loose_pending:
			loose_pending = false
			_loose()


## The string is let go: the arrow leaves, with its speed from the draw and, with step four, a kick.
func _loose() -> void:
	var speed := launch_speed(draw_at_release)
	if step >= Step.RELEASE:
		kick_amount = draw_at_release
		kick_clock = 0.0
	thwip_player.pitch_scale = lerpf(0.9, 1.1, draw_at_release)
	thwip_player.play()
	loosed.emit(draw_at_release, speed)


## Step four: a longer draw sends the arrow faster. Without it every arrow leaves at the same speed.
func launch_speed(from_draw: float) -> float:
	if step >= Step.RELEASE:
		return lerpf(ARROW_SPEED_SLACK, ARROW_SPEED_FULL, from_draw)
	return ARROW_SPEED_FIXED
