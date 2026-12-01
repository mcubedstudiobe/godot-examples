class_name JumpPad
extends Area3D
## The jump pad, and the whole lesson. A plush lands on the drum's skin; the Area3D sees it and the pad does the rest:
## it sinks under the plush for a few frames, then launches it with one velocity and snaps up past its rest height. The plush
## is never moved by a tween: its position comes from `velocity` and gravity alone. Every number is a constant here.

## The pad took the plush's weight and began to sink (the plush is its rider).
signal loaded(rider: Jumper)
## The launch: the velocity was just set.
signal fired(rider: Jumper)

## The one launch velocity, in metres a second. The plain pad and every other stage use exactly this.
const LAUNCH_SPEED := 6.4
const LAUNCH_SIDE := 3.6
## Step 1: how far the skin sinks and how long that takes.
const SINK_DEPTH := 0.3
const SINK_SECONDS := 0.1
## Step 2: how far above its rest height the skin snaps, how fast, and how long it takes to jiggle back to rest.
const OVERSHOOT := 0.2
const SNAP_SECONDS := 0.07
const SETTLE_SECONDS := 0.8
## Step 3: how flat the plush gets while the pad sinks, how long it gets while it takes off, and how it returns.
const SQUASH := 0.38
const STRETCH := 0.36
const STRETCH_SECONDS := 0.06
const SHAPE_BACK_SECONDS := 0.5

var steps := Steps.new()
## How far the top of the skin is above its rest height; below zero while it is sunk.
var top := 0.0
var rider: Jumper
var tween: Tween
var rider_tween: Tween


func _ready() -> void:
	body_entered.connect(_on_body_entered)


## The Area3D saw something land on the skin.
func _on_body_entered(body: Node3D) -> void:
	if body is Jumper and rider == null and body.velocity.y <= 0.0:
		_load(body)


func _load(plush: Jumper) -> void:
	rider = plush
	plush.locked = true
	plush.riding = true
	loaded.emit(plush)
	if not steps.sink:
		_fire()
		return
	_kill_tweens()
	tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "top", -SINK_DEPTH, SINK_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_fire)
	if steps.shape:
		rider_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		rider_tween.tween_property(plush, "squash", SQUASH, SINK_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Set the launch velocity once. Gravity, applied by move_and_slide, draws the whole arc; the plush's position is never tweened.
func _fire() -> void:
	var plush := rider
	plush.velocity.x = LAUNCH_SIDE
	plush.velocity.y = LAUNCH_SPEED
	plush.liftoff()
	plush.riding = false
	plush.locked = false
	rider = null
	fired.emit(plush)
	if steps.jiggle:
		tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tween.tween_property(self, "top", OVERSHOOT, SNAP_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(self, "top", 0.0, SETTLE_SECONDS).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	else:
		top = 0.0
	if steps.shape:
		_kill_rider_tween()
		rider_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		rider_tween.tween_property(plush, "squash", -STRETCH, STRETCH_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		rider_tween.tween_property(plush, "squash", 0.0, SHAPE_BACK_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _physics_process(_delta: float) -> void:
	# While the pad is loaded the plush's feet ride the skin down.
	if rider != null:
		rider.give = minf(top, 0.0)


func _kill_tweens() -> void:
	if tween != null:
		tween.kill()
	_kill_rider_tween()


func _kill_rider_tween() -> void:
	if rider_tween != null:
		rider_tween.kill()


## Back to rest, with every tween stopped.
func reset() -> void:
	_kill_tweens()
	tween = null
	rider_tween = null
	if rider != null:
		rider.riding = false
		rider.locked = false
	rider = null
	top = 0.0
