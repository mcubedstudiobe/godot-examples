class_name Race
extends Node3D
## A beach race on one looped path. You drive the blue cart with the throttle (W, Up, Space or a gamepad trigger); three plush
## rivals follow the same path at their own paces. Press 0 for the plain race, where nothing holds the field together, then
## 1 to 4 to add each step of rubber_band.gd on top of the one before.
##
## This file is the race: the track, the carts, the camera and the input. The lesson is in rubber_band.gd.
##
##   0 to 4   pick a step and start the race again       R   start again       H   show or hide this guide
##   K, J     skip 10 s, or 1 s, of the race clock (the race plays out at its fixed step, no frames are drawn)
##   E        skip to the last stretch before the line   C   camera: follow you, the whole field from above, or the finish line

const SEED := 20261201
const KEY_STEPS := {KEY_0: 0, KEY_1: 1, KEY_2: 2, KEY_3: 3, KEY_4: 4}
const STEP_NAMES := [
	"the plain race: every racer holds its own pace and the field spreads out",
	"step 1: compare progress, not position: how far along the path each rival is, set against you",
	"step 2: a rival behind you gets a bonus to top speed, a rival ahead loses some, in proportion to the gap",
	"step 3: the bonus is capped at a few percent",
	"step 4: speed changes blend over two seconds, and the rope is let go inside the finish zone",
]
## The fixed step the race runs at, in seconds.
const SIM_STEP := 1.0 / 60.0
const LAPS := 3
## Your cart's top speed and how quickly it gains and loses speed, in metres per second (and per second).
const PLAYER_TOP := 6.0
const PLAYER_ACCEL := 4.0
const PLAYER_DECEL := 1.5
## How quickly a rival gets up to its pace, and how hard every racer brakes after the line.
const RIVAL_ACCEL := 4.0
const BRAKE_AFTER_LINE := 3.0
## Seconds skipped by K and J, and how many metres before the line E stops.
const SKIP_COARSE := 10.0
const SKIP_FINE := 1.0
const LAST_STRETCH_METRES := 54.0
## Each rival's pace as a fraction of your top speed, nudged a little by the seed.
const PACE := {Racer.Role.LEADER: 1.05, Racer.Role.MID: 1.012, Racer.Role.TAIL: 0.952}
const PACE_JITTER := 0.002
## One set of camera rigs for a tall window and one for a wide one. `keep_width` is true for the tall one.
##  - follow: across, ahead and up from your cart, where it looks, and the field of view
##  - overview: for the plain race, a high camera behind the field, looking down the straight, so the gap shows in the world
##  - track: for the finish, a camera a little ahead of the pack, looking back, so the four carts come at the lens. `side` moves
##    it across the track (0 is the centre line, negative the infield side), so the carts line up in depth
const RIGS := {
	"tall": {
		"keep_width": true, "fov": 50.0,
		"follow": {"side": 8.0, "ahead": 2.2, "up": 3.4, "look_ahead": 0.8, "look_side": -0.6, "look_y": -0.2},
		"overview": {"back": 70.0, "side": 12.0, "up": 5.0, "look_ahead": -34.0, "look_y": 0.0, "fov": 44.0},
		"track": {"ahead": 6.0, "side": -6.4, "up": 1.9, "look_y": 0.9, "hold_beyond": 22.0, "fov": 60.0},
		"strip": Vector2(290.0, 546.0), "strip_width": 250.0, "labels_below": false, "label_size": 12,
	},
	"wide": {
		"keep_width": false, "fov": 38.0,
		"follow": {"side": 12.0, "ahead": 3.4, "up": 5.2, "look_ahead": 1.6, "look_side": -0.6, "look_y": 0.7},
		"overview": {"back": 76.0, "side": 28.0, "up": 8.0, "look_ahead": -40.0, "look_y": 5.0, "fov": 40.0},
		"track": {"ahead": 8.6, "up": 2.2, "look_y": 1.45, "hold_beyond": 22.0, "fov": 46.0},
		"strip": Vector2(346.0, 208.0), "strip_width": 220.0, "labels_below": false, "label_size": 9,
	},
}
## Sounds: a soft rolling loop whose volume and pitch follow your speed, a two-note sting for the first finisher, a quiet
## wave wash behind everything, and a distant gull now and then.
const ROLL_SOUND := preload("res://sounds/roll.wav")
const STING_SOUND := preload("res://sounds/finish.wav")
const SURF_SOUND := preload("res://sounds/surf.wav")
const GULL_SOUND := preload("res://sounds/gull.wav")
const ROLL_DB_STILL := -60.0
const ROLL_DB_TOP := -6.0
const ROLL_PITCH_STILL := 0.8
const ROLL_PITCH_TOP := 1.1
const STING_DB := -8.0
const SURF_DB := -22.0
const GULL_DB := -18.0
const GULL_FIRST_SECONDS := 4.0
const GULL_GAP_MIN := 9.0
const GULL_GAP_MAX := 16.0
const CAMERA_RATE := 5.0
## The rivals within this many metres of you pull the camera toward them, by at most the lean.
const CAMERA_REACH := 24.0
const CAMERA_LEAN := 7.0

enum View { FOLLOW, OVERVIEW, TRACK }

@export var step: RubberBand.Step = RubberBand.Step.SMOOTH

var track := Track.new()
var scenery := Scenery.new()
var camera := Camera3D.new()
var hud := Hud.new()
var racers: Array[Racer] = []
var you: Racer
var rivals: Array[Racer] = []
var race_metres := 0.0
var ticks := 0
var clock := 0.0
var view := View.FOLLOW
var rig: Dictionary = {}
var cam_pos := Vector3.ZERO
var cam_look := Vector3.ZERO
var finish_order: Array[Racer] = []
var skipped := 0.0
var rng := RandomNumberGenerator.new()
var roll_player := AudioStreamPlayer.new()
var sting_player := AudioStreamPlayer.new()
var surf_player := AudioStreamPlayer.new()
var gull_player := AudioStreamPlayer.new()
var next_gull := GULL_FIRST_SECONDS
var gull_rng := RandomNumberGenerator.new()


func _ready() -> void:
	_input_map()
	add_child(scenery)
	add_child(track)
	track.build()
	race_metres = float(LAPS) * track.lap
	scenery.build(track)
	var specs := [
		[Racer.Role.YOU, Color("#2f78ff"), "YOU", -1.0],
		[Racer.Role.LEADER, Color("#ff4757"), "RED", 3.0],
		[Racer.Role.MID, Color("#a56bff"), "PURPLE", 1.0],
		[Racer.Role.TAIL, Color("#2fcf8f"), "GREEN", -3.0],
	]
	rng.seed = SEED
	for spec in specs:
		var racer := Racer.new()
		track.path.add_child(racer)
		var role: Racer.Role = spec[0]
		var pace := PLAYER_TOP
		if role != Racer.Role.YOU:
			pace = PLAYER_TOP * (float(PACE[role]) + rng.randf_range(-PACE_JITTER, PACE_JITTER))
		racer.setup(role, spec[1], spec[2], spec[3], pace)
		racers.append(racer)
		if role == Racer.Role.YOU:
			you = racer
		else:
			rivals.append(racer)
	add_child(camera)
	camera.current = true
	var attributes := CameraAttributesPractical.new()
	attributes.dof_blur_far_enabled = true
	attributes.dof_blur_far_distance = 90.0
	attributes.dof_blur_far_transition = 140.0
	attributes.dof_blur_amount = 0.03
	camera.attributes = attributes
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.race = self
	layer.add_child(hud)
	roll_player.stream = _loop(ROLL_SOUND)
	roll_player.volume_db = -80.0
	add_child(roll_player)
	sting_player.stream = STING_SOUND
	sting_player.volume_db = STING_DB
	add_child(sting_player)
	surf_player.stream = _loop(SURF_SOUND)
	surf_player.volume_db = SURF_DB
	add_child(surf_player)
	gull_player.stream = GULL_SOUND
	gull_player.volume_db = GULL_DB
	add_child(gull_player)
	gull_rng.seed = SEED
	var size := get_viewport().get_visible_rect().size
	rig = RIGS["wide"] if size.x >= size.y else RIGS["tall"]
	camera.keep_aspect = Camera3D.KEEP_WIDTH if rig["keep_width"] else Camera3D.KEEP_HEIGHT
	camera.fov = rig["fov"]
	hud.strip_at = rig["strip"]
	hud.strip_width = rig["strip_width"]
	hud.labels_below = rig["labels_below"]
	hud.label_size = rig["label_size"]
	reset()


func _input_map() -> void:
	if InputMap.has_action(&"throttle"):
		return
	InputMap.add_action(&"throttle", 0.02)
	for key in [KEY_W, KEY_UP, KEY_SPACE]:
		var e := InputEventKey.new()
		e.physical_keycode = key
		InputMap.action_add_event(&"throttle", e)
	var trigger := InputEventJoypadMotion.new()
	trigger.axis = JOY_AXIS_TRIGGER_RIGHT
	trigger.axis_value = 1.0
	InputMap.action_add_event(&"throttle", trigger)


## Set every racer on the start line, side by side, and start the clock again at this step.
func reset() -> void:
	view = View.OVERVIEW if step == RubberBand.Step.PLAIN else View.FOLLOW
	next_gull = GULL_FIRST_SECONDS
	gull_rng.seed = SEED
	ticks = 0
	clock = 0.0
	skipped = 0.0
	finish_order.clear()
	for racer in racers:
		racer.start_over()
	_place()
	hud.reset()
	hud.guide.text = "W, Up, Space or a trigger: throttle    0 to 4: pick a step    R: start again    K, J: skip ahead    E: last stretch    C: camera    H: hide this\nstep %d  ·  %s" % [step, STEP_NAMES[step]]
	_set_camera_fov()
	_snap_camera()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if KEY_STEPS.has(key.keycode):
		step = KEY_STEPS[key.keycode]
		reset()
	elif key.keycode == KEY_R:
		reset()
	elif key.keycode == KEY_H:
		hud.guide.visible = not hud.guide.visible
	elif key.keycode == KEY_K:
		skip(SKIP_COARSE)
	elif key.keycode == KEY_J:
		skip(SKIP_FINE)
	elif key.keycode == KEY_E:
		skip_to_last_stretch()
	elif key.keycode == KEY_C:
		set_view(((view + 1) % 3) as View)


func _physics_process(_delta: float) -> void:
	_sim(SIM_STEP)
	_place()


## Skip the race clock ahead: the same fixed step, run without drawing a frame, with your throttle held as it is now.
func skip(seconds: float) -> void:
	for i in int(round(seconds / SIM_STEP)):
		_sim(SIM_STEP)
	skipped += seconds
	_place()
	_snap_camera()


## Skip until the race leader is `LAST_STRETCH_METRES` short of the line.
func skip_to_last_stretch() -> void:
	var n := 0
	while _front_distance() < race_metres - LAST_STRETCH_METRES and n < 60 * 600:
		_sim(SIM_STEP)
		n += 1
	skipped += float(n) * SIM_STEP
	_place()
	_snap_camera()


func _front_distance() -> float:
	var best := 0.0
	for r in racers:
		best = maxf(best, r.distance)
	return best


## One fixed step of the race: you, then each rival and the rope.
func _sim(dt: float) -> void:
	ticks += 1
	clock += dt
	var throttle := Input.get_action_strength(&"throttle")
	_step_you(dt, throttle)
	for rival in rivals:
		_step_rival(rival, dt)
	for racer in racers:
		_advance(racer, dt)


func _step_you(dt: float, throttle: float) -> void:
	if you.finished:
		you.speed = move_toward(you.speed, 0.0, BRAKE_AFTER_LINE * dt)
		return
	var goal := PLAYER_TOP * throttle
	var rate := PLAYER_ACCEL if goal > you.speed else PLAYER_DECEL
	you.speed = move_toward(you.speed, goal, rate * dt)
	you.speed_target = goal


func _step_rival(rival: Racer, dt: float) -> void:
	rival.gap = RubberBand.progress_gap(you.progress, rival.progress, track.lap)
	if rival.finished:
		rival.speed = move_toward(rival.speed, 0.0, BRAKE_AFTER_LINE * dt)
		return
	# The rope: the gap above (how far this rival is behind you along the path), the bonus that gap asks for, and the bonus it drives with.
	rival.bonus_target = RubberBand.target_bonus(rival.gap, step, race_metres - rival.distance) if step >= RubberBand.Step.STRETCH else 0.0
	rival.bonus = RubberBand.blend(rival.bonus, rival.bonus_target, dt, step)
	rival.speed_target = rival.base_pace * (1.0 + rival.bonus_target)
	rival.speed = move_toward(rival.speed, rival.base_pace * (1.0 + rival.bonus), RIVAL_ACCEL * dt)


func _advance(racer: Racer, dt: float) -> void:
	racer.distance += racer.speed * dt
	racer.progress = racer.distance
	if not racer.finished and racer.distance >= race_metres:
		racer.finished = true
		racer.finish_time = clock - (racer.distance - race_metres) / maxf(racer.speed, 0.01)
		finish_order.append(racer)
		if finish_order.size() == 1:
			sting_player.play()


## Put every cart where its racer is, and the camera where it should be.
func _place() -> void:
	for racer in racers:
		racer.cart.roll(racer.distance, clock)


func _process(delta: float) -> void:
	var target := _camera_goal()
	var k := 1.0 - exp(-CAMERA_RATE * delta)
	cam_pos = cam_pos.lerp(target[0], k)
	cam_look = cam_look.lerp(target[1], k)
	_aim_camera()
	for racer in racers:
		_pose(racer, delta)
	_sound(delta)


## A copy of a recording that plays round and round.
func _loop(wav: AudioStreamWAV) -> AudioStreamWAV:
	var copy: AudioStreamWAV = wav.duplicate()
	copy.loop_mode = AudioStreamWAV.LOOP_FORWARD
	copy.loop_begin = 0
	copy.loop_end = int(wav.get_length() * wav.mix_rate)
	return copy


func _sound(_delta: float) -> void:
	var ratio := clampf(you.speed / PLAYER_TOP, 0.0, 1.0)
	roll_player.volume_db = lerpf(ROLL_DB_STILL, ROLL_DB_TOP, sqrt(ratio))
	roll_player.pitch_scale = lerpf(ROLL_PITCH_STILL, ROLL_PITCH_TOP, ratio)
	if not roll_player.playing:
		roll_player.play()
	if not surf_player.playing:
		surf_player.play()
	if clock >= next_gull:
		gull_player.pitch_scale = gull_rng.randf_range(0.9, 1.1)
		gull_player.play()
		next_gull = clock + gull_rng.randf_range(GULL_GAP_MIN, GULL_GAP_MAX)


## Face, lean and glance: the leader glances back over its shoulder when it is clear ahead, a trailing racer leans forward in
## its seat, and everybody else turns its face toward the camera.
func _pose(racer: Racer, delta: float) -> void:
	var d := racer.driver
	d.goal_lean = 0.0
	d.goal_lid = 0.0
	d.goal_wide = 0.0
	d.goal_mouth = Vector3(0.1, 0.02, 0.2)
	d.look_at_point(camera.global_position)
	match racer.role:
		Racer.Role.LEADER:
			d.goal_lid = 0.3
			d.goal_mouth = Vector3(0.16, 0.04, 1.0)
			if racer.finished or fposmod(clock, 5.0) < 2.2:
				d.goal_yaw = 100.0
		Racer.Role.TAIL:
			d.goal_lean = 16.0
			d.goal_wide = 0.5
			d.goal_mouth = Vector3(0.12, 0.065, 0.5)
		Racer.Role.YOU:
			d.goal_mouth = Vector3(0.13, 0.035, 0.7)
	d.step(delta)


## Switch the camera: follow you, watch the whole field from behind, or ride just ahead of the pack.
func set_view(next: View) -> void:
	view = next
	_set_camera_fov()
	_snap_camera()


func _set_camera_fov() -> void:
	var key := "follow" if view == View.FOLLOW else ("overview" if view == View.OVERVIEW else "track")
	camera.fov = rig[key].get("fov", rig["fov"])


## Where the camera wants to be, and what it wants to look at.
func _camera_goal() -> Array:
	match view:
		View.OVERVIEW:
			var o: Dictionary = rig["overview"]
			var f := track.frame_at(you.distance - o["back"], -o["side"])
			var target := track.frame_at(you.distance + o["look_ahead"], 0.0)
			return [f.origin + Vector3.UP * o["up"], target.origin + Vector3.UP * o["look_y"]]
		View.TRACK:
			var t: Dictionary = rig["track"]
			var centre := 0.0
			for r in racers:
				centre += r.distance
			centre /= float(racers.size())
			var along := minf(centre + t["ahead"], race_metres + t["hold_beyond"])
			var f := track.frame_at(along, t.get("side", 0.0))
			var target := track.frame_at(centre, 0.0)
			return [f.origin + Vector3.UP * t["up"], target.origin + Vector3.UP * t["look_y"]]
	var r: Dictionary = rig["follow"]
	var f := track.frame_at(you.progress + _pack_shift(), you.lane)
	var right := -f.basis.x
	var at: Vector3 = f.origin + right * r["side"] + f.basis.z * r["ahead"] + Vector3.UP * r["up"]
	var look: Vector3 = f.origin + f.basis.z * r["look_ahead"] + right * r["look_side"] + Vector3.UP * r["look_y"]
	return [at, look]


## How far the camera leans from you toward the rivals near you, along the path, so the nearest ones stay in frame.
func _pack_shift() -> float:
	var total := 0.0
	var count := 0
	for rival in rivals:
		var ahead := -RubberBand.progress_gap(you.progress, rival.progress, track.lap)
		if absf(ahead) < CAMERA_REACH:
			total += ahead
			count += 1
	return clampf(total / float(maxi(count, 1)), -CAMERA_LEAN, CAMERA_LEAN)


func _snap_camera() -> void:
	var goal := _camera_goal()
	cam_pos = goal[0]
	cam_look = goal[1]
	_aim_camera()


func _aim_camera() -> void:
	camera.global_position = cam_pos
	camera.look_at(cam_look, Vector3.UP)


## One CSV row per frame: every racer's progress, gap, bonus and speed, for logging.
func frame_row() -> Array:
	var row: Array = [ticks, step, snappedf(clock, 0.0001)]
	for r in racers:
		row.append_array([snappedf(r.progress, 0.001), snappedf(r.distance, 0.001), snappedf(r.gap, 0.001),
				snappedf(r.bonus_target, 0.00001), snappedf(r.bonus, 0.00001), snappedf(r.speed_target, 0.0001),
				snappedf(r.speed, 0.0001), int(r.finished)])
	return row
