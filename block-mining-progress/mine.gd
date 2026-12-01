class_name MineScene
extends Node3D
## A crystal mine with a plush miner. Hold the left mouse button (or Space) to mine the rock in front of it. Press 0 for the plain
## version, where nothing happens for a second and the rock is simply gone, then 1 to 4 to add each step of mining.gd on top of the
## one before.
##
## This file is the scene: the camera, the input, the plush, the rocks, the chips, the nugget and the sounds. The lesson is in
## mining.gd, and the fractures are drawn by rock.gdshader.

const MINER_SCENE := preload("res://miner.tscn")
const TAP := preload("res://sounds/tap.wav")
const BURST := preload("res://sounds/burst.wav")
const CHIME := preload("res://sounds/chime.wav")
const KEY_STAGES := {KEY_0: 0, KEY_1: 1, KEY_2: 2, KEY_3: 3, KEY_4: 4}
const STAGE_NAMES := [
	"the plain version: hold the button for a second and the rock is gone",
	"step 1: the rock's shader takes the progress and draws fractures that deepen as it climbs",
	"step 2: each step of the second throws a few chips off the rock",
	"step 3: each tap lands a little higher in pitch than the last",
	"step 4: the last step is a burst, and a nugget drops out and slides to the plush",
]
## Where the miner stands, which way it faces (degrees about the vertical, 0 is straight at the camera's z axis), and where the
## nugget stops: at the miner's feet, in the miner's own space.
const MINER_AT := Vector3(-0.55, 0.0, 0.0)
const MINER_YAW := 48.0
## How far the head turns towards the camera on top of the body (the shoulders turn with it, and the miner places the arms to match).
const LOOK_YAW := 22.0
## How much larger the nugget is when held up, so it reads at phone size.
const HELD_SCALE := 1.8
const NUGGET_STOP := Vector3(-0.4, 0.0, 0.5)
## How far the rock sits off the pick's line, away from the camera, so the strike lands where the camera can see it.
const ROCK_ASIDE := 0.3
## How many different rocks come up in turn.
const ROCK_SEEDS := [3, 11, 7, 19, 5, 23]
## Chips: how many of the step's and the burst's go where, and how big and fast they are.
const STEP_CHIP_SIZE := Vector2(0.016, 0.036)
const STEP_CHIP_SPEED := Vector2(1.3, 2.4)
const BURST_CHIP_SIZE := Vector2(0.03, 0.095)
const BURST_CHIP_SPEED := Vector2(1.8, 3.6)
## Volumes in decibels, and a small random-free offset for each of the sounds.
const TAP_DB := -4.0
const BURST_DB := 0.0
const CHIME_DB := -5.0
## How long after the pick lands the rock is hidden in the plain version, how long before a fresh rock rises, and each part of the
## nugget's pick-up: the pause, the reach, the lift to the lamp, the hold up to the light, and the tuck away.
const REST_SECONDS := 0.55
const PAUSE_SECONDS := 0.2
const REACH_SECONDS := 0.4
const LIFT_SECONDS := 0.45
const HOLD_SECONDS := 1.5
const TUCK_SECONDS := 0.3
## The cameras: one for a tall window (the Short) and one for a wide one (X). `fov` is the horizontal field of view when the
## window is tall (the camera keeps the width) and the vertical one when it is wide.
const RIGS := {
	"tall": {"position": Vector3(0.7, 1.15, 4.3), "look": Vector3(-0.1, 0.62, 0.3), "fov": 40.0, "keep_width": true},
	"wide": {"position": Vector3(0.8, 1.1, 4.8), "look": Vector3(-0.05, 0.6, 0.3), "fov": 34.0, "keep_width": false},
}

enum Phase { READY, BROKEN, PAUSE, REACH, LIFT, HOLD, TUCK }

signal rock_ready(rock: Rock)
signal rock_gone
signal nugget_picked
signal nugget_tucked

@export var stage: Mining.Step = Mining.Step.FINISH

var scenery := Scenery.new()
var lesson := Mining.new()
var miner: Miner
var rock: Rock
var chips := Chips.new()
var nugget := Nugget.new()
var camera := Camera3D.new()
var tap_player := AudioStreamPlayer.new()
var burst_player := AudioStreamPlayer.new()
var chime_player := AudioStreamPlayer.new()
var guide := Label.new()
var cam_position := Vector3.ZERO
var cam_look := Vector3.ZERO
var phase := Phase.READY
var phase_time := 0.0
var rocks_made := 0
var after_hit := 0.0
var nugget_grip := Vector3.ZERO
var taps_played := 0
## Every tap this rock has had: the step, the pitch and the tick it landed on (for the capture log).
var tap_log: Array = []


func _ready() -> void:
	scenery.build()
	add_child(scenery)
	add_child(lesson)
	miner = MINER_SCENE.instantiate()
	add_child(miner)
	miner.position = MINER_AT
	miner.rotation_degrees.y = MINER_YAW
	miner.look_toward = LOOK_YAW
	add_child(chips)
	add_child(nugget)
	nugget.floor_y = 0.0
	var rig: Dictionary = RIGS["tall"]
	camera.position = rig["position"]
	camera.fov = rig["fov"]
	add_child(camera)
	camera.current = true
	for player: AudioStreamPlayer in [tap_player, burst_player, chime_player]:
		add_child(player)
	tap_player.stream = TAP
	tap_player.volume_db = TAP_DB
	burst_player.stream = BURST
	burst_player.volume_db = BURST_DB
	chime_player.stream = CHIME
	chime_player.volume_db = CHIME_DB
	guide.position = Vector2(8.0, 6.0)
	guide.add_theme_font_size_override(&"font_size", 9)
	var layer := CanvasLayer.new()
	layer.add_child(guide)
	add_child(layer)
	lesson.stepped.connect(_on_stepped)
	lesson.broke.connect(_on_broke)
	nugget.stopped.connect(_on_nugget_stopped)
	get_viewport().size_changed.connect(_fit_camera)
	_fit_camera()
	reset()


func _fit_camera() -> void:
	var size := get_viewport().get_visible_rect().size
	var rig: Dictionary = RIGS["tall" if size.y > size.x else "wide"]
	cam_position = rig["position"]
	cam_look = rig["look"]
	camera.fov = rig["fov"]
	camera.keep_aspect = Camera3D.KEEP_WIDTH if rig["keep_width"] else Camera3D.KEEP_HEIGHT
	apply_camera()


func apply_camera() -> void:
	camera.global_position = cam_position
	camera.look_at(cam_look, Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).physical_keycode
		if KEY_STAGES.has(key):
			stage = KEY_STAGES[key]
			reset()
		elif key == KEY_R:
			reset()
		elif key == KEY_H:
			guide.visible = not guide.visible


## Set the mine out again at the current stage: a fresh rock, nothing in flight and the plush at ease.
func reset() -> void:
	lesson.step = stage
	lesson.reset()
	chips.reset()
	chips.floor_y = 0.0
	nugget.hide_now()
	if nugget.get_parent() != self:
		nugget.reparent(self, false)
	nugget.scale = Vector3.ONE
	if rock != null:
		rock.queue_free()
		rock = null
	miner.reset_pose()
	miner.look_toward = LOOK_YAW
	miner.lamp_target = global_position + Vector3(0.25, 0.5, 0.6)
	phase = Phase.READY
	phase_time = 0.0
	rocks_made = 0
	after_hit = 0.0
	taps_played = 0
	tap_log.clear()
	_set_guide()
	_spawn_rock(false)


func _set_guide() -> void:
	guide.text = "hold the mouse button or Space to mine\n0-4 stage   R reset   H hide this\n\nstage %d: %s" % [stage, STAGE_NAMES[stage]]


func _strike_tip_world() -> Vector3:
	var pose := Miner.swing_pose(1.0)
	var grip: Vector3 = pose[0]
	var shaft: Vector3 = pose[1]
	var bar: Vector3 = pose[2]
	return miner.to_global(miner.torso(grip + shaft * (Miner.SHAFT_ALONG - Miner.HEAD_DROOP) + bar * Miner.HEAD_ACROSS))


func _forward() -> Vector3:
	return miner.global_basis * Vector3(0.0, 0.0, 1.0)


func _spawn_rock(rises: bool) -> void:
	rock = Rock.new()
	add_child(rock)
	rock.shape(ROCK_SEEDS[rocks_made % ROCK_SEEDS.size()])
	rock.position = miner.position + _forward() * 1.1
	var across := _forward().cross(Vector3.UP)
	rock.place_against(_strike_tip_world(), _forward(), -across * ROCK_ASIDE)
	rock.fan_toward(camera.global_position)
	rocks_made += 1
	lesson.reset()
	taps_played = 0
	tap_log.clear()
	if rises:
		rock.appear()
		chips.dust(rock.global_position + Vector3(0.0, 0.04, 0.0), 4, 0.55, 0.15)
	phase = Phase.READY
	phase_time = 0.0
	rock_ready.emit(rock)


func _physics_process(delta: float) -> void:
	phase_time += delta
	var pressed := Input.is_action_pressed(&"mine")
	match phase:
		Phase.READY:
			_mine(delta, pressed)
		Phase.BROKEN:
			_after_break(delta)
		Phase.PAUSE, Phase.REACH, Phase.LIFT, Phase.HOLD, Phase.TUCK:
			_collect(delta)
	if rock != null:
		rock.step(delta)
	miner.step(delta)
	chips.step(delta)
	nugget.step(delta)
	_hold_nugget()


## One tick of mining a rock: the lesson counts the hold, and the scene follows it.
func _mine(delta: float, pressed: bool) -> void:
	lesson.update(delta, pressed)
	var worked := stage >= Mining.Step.FRACTURES
	rock.set_progress(lesson.progress if worked else 0.0)
	if worked and pressed:
		miner.swing = _swing_at(lesson.held)
		miner.grit = 1.0
	elif not pressed:
		miner.swing = move_toward(miner.swing, 0.0, delta * 6.0)
		miner.grit = move_toward(miner.grit, 0.0, delta * 6.0)


## The swing at a moment of the hold. The pick lands at the end of every step, so each step is one swing: a short back-swing from
## where the last one landed, then the strike. The first swing starts from the raised pick.
func _swing_at(held: float) -> float:
	var period := Mining.MINE_SECONDS / float(Mining.STEPS)
	if held <= 0.0:
		return 0.0
	var index := clampi(ceili(held / period - 0.0001), 1, Mining.STEPS)
	var u := clampf((held - float(index - 1) * period) / period, 0.0, 1.0)
	var back := 0.42
	if index == 1:
		return pow(maxf(u - back, 0.0) / (1.0 - back), 2.2)
	var low := 0.28
	if u < back:
		return lerpf(1.0, low, 1.0 - pow(1.0 - u / back, 2.0))
	return lerpf(low, 1.0, pow((u - back) / (1.0 - back), 2.2))


func _on_stepped(index: int, pitch: float) -> void:
	var worked := stage >= Mining.Step.FRACTURES
	if not worked:
		return
	tap_player.pitch_scale = pitch
	tap_player.play()
	taps_played += 1
	tap_log.append({"step": index, "pitch": pitch, "frame": Engine.get_physics_frames()})
	rock.tap(1.0)
	var tip := _strike_tip_world()
	if stage >= Mining.Step.DEBRIS and not (index == Mining.STEPS and stage >= Mining.Step.FINISH):
		chips.throw(tip, Mining.CHIPS_PER_STEP, STEP_CHIP_SIZE, STEP_CHIP_SPEED, Vector3(0.7, 1.0, -0.55), 0.9)
		chips.dust(tip, 1, 0.22, 0.12)


func _on_broke() -> void:
	var center := rock.global_position + Vector3(0.0, 0.4, 0.0)
	after_hit = 0.0
	if stage >= Mining.Step.FINISH:
		rock.visible = false
		chips.throw(center, Mining.BURST_CHIPS, BURST_CHIP_SIZE, BURST_CHIP_SPEED, Vector3(0.45, 1.1, -0.6), 1.1)
		chips.dust(center, 6, 0.8, 0.3)
		burst_player.play()
		nugget.drop(center, miner.to_global(NUGGET_STOP))
		phase = Phase.BROKEN
	else:
		# The plain ending, and every step before the last: the rock is simply gone.
		rock.visible = false
		phase = Phase.BROKEN
	phase_time = 0.0
	rock_gone.emit()


func _after_break(delta: float) -> void:
	after_hit += delta
	miner.swing = move_toward(miner.swing, 0.0 if stage < Mining.Step.FINISH else 0.5, delta * 4.0)
	miner.grit = move_toward(miner.grit, 0.0, delta * 5.0)
	if stage < Mining.Step.FINISH and phase_time >= REST_SECONDS:
		rock.queue_free()
		_spawn_rock(true)


func _on_nugget_stopped() -> void:
	if phase == Phase.BROKEN:
		chime_player.play()
		phase = Phase.PAUSE
		phase_time = 0.0


## The nugget's pick-up, one tick: a pause, the right paw reaches down to it, lifts it to the lamp, holds it up delighted, and
## tucks it away before the next rock rises.
func _collect(delta: float) -> void:
	match phase:
		Phase.PAUSE:
			miner.swing = move_toward(miner.swing, 0.0, delta * 3.0)
			if phase_time >= PAUSE_SECONDS:
				phase = Phase.REACH
				phase_time = 0.0
				miner.carry_goal = 1.0
				miner.crouch_goal = 1.0
				miner.delight_goal = 0.3
		Phase.REACH:
			miner.free_goal = miner.to_local(nugget.global_position) + Vector3(0.0, 0.09, 0.0)
			if phase_time >= REACH_SECONDS:
				nugget.state = Nugget.State.HELD
				nugget.scale = Vector3.ONE * HELD_SCALE
				nugget_picked.emit()
				phase = Phase.LIFT
				phase_time = 0.0
				miner.crouch_goal = 0.0
		Phase.LIFT:
			miner.free_goal = miner.torso(Miner.LIFT_AT)
			miner.lamp_target = nugget.global_position
			if phase_time >= LIFT_SECONDS:
				phase = Phase.HOLD
				phase_time = 0.0
				miner.delight_goal = 1.0
				nugget.sparkle(true)
		Phase.HOLD:
			miner.lamp_target = nugget.global_position
			miner.free_goal = miner.torso(Miner.LIFT_AT + Vector3(0.0, 0.015 * sin(phase_time * 5.0), 0.0))
			if phase_time >= HOLD_SECONDS and not _holds_for_capture():
				phase = Phase.TUCK
				phase_time = 0.0
				nugget.sparkle(false)
		Phase.TUCK:
			nugget.scale = Vector3.ONE * HELD_SCALE * clampf(1.0 - phase_time / TUCK_SECONDS, 0.0, 1.0)
			miner.free_goal = miner.torso(Miner.LIFT_AT.lerp(Miner.HIP_PAW, clampf(phase_time / TUCK_SECONDS, 0.0, 1.0)))
			if phase_time >= TUCK_SECONDS:
				nugget.hide_now()
				nugget.scale = Vector3.ONE
				miner.carry_goal = 0.0
				miner.delight_goal = 0.0
				nugget_tucked.emit()
				rock.queue_free()
				_spawn_rock(true)


## While the miner holds the nugget, it rides in the right paw: set from the paw's world position (the paw's own scale, which the
## stretched arm changes, must not reach it), turning slowly so the light runs over it.
func _hold_nugget() -> void:
	if nugget.state != Nugget.State.HELD:
		return
	var hand := miner.motion.hand_world_r
	nugget.global_position = hand.origin + hand.basis.y.normalized() * (Miner.PAW_REACH + 0.17)
	nugget.rotation.y += 0.04


## The capture driver may ask the miner to keep holding the nugget up (the last frame of the payoff).
var hold_forever := false


func _holds_for_capture() -> bool:
	return hold_forever
