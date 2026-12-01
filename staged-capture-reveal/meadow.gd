class_name Meadow
extends Node3D
## A misty morning meadow. A plush in a yellow slicker throws a glass capsule at a grumpy raincloud, and the capsule sucks it in,
## drops to the grass and settles. Then comes the lesson, which is all in staged_catch.gd: one roll the moment the capsule settles,
## a number of wobbles from the margin, pauses that grow, and two endings.
##
## Space throws. 0 to 4 switch the steps on one by one (0 is the plain capture, 4 has everything), F1 to F8 pick which seeded
## throw comes next, R puts everything back, H hides this text. This file is the meadow: the throw, the fall, the way the plush
## and the cloud react, and the hand-off to the lesson's schedule.

signal thrown(seed_value: int)
signal settled(info: Dictionary)
signal gap_started(index: int, seconds: float)
signal wobble_started(index: int)
signal ended(caught: bool, staged: bool)

enum Phase { READY, PREP, WINDUP, FLIGHT, FALL, PLAN, ENDING, DONE }
enum CloudMode { HOVER, SUCKED, INSIDE, FREE, PERCH, GONE }

const CATCHER_SCENE := preload("res://catcher.tscn")
const KEY_STAGES := {KEY_0: 0, KEY_1: 1, KEY_2: 2, KEY_3: 3, KEY_4: 4}
const KEY_SEEDS := {KEY_F1: 0, KEY_F2: 1, KEY_F3: 2, KEY_F4: 3, KEY_F5: 4, KEY_F6: 5, KEY_F7: 6, KEY_F8: 7}
const STAGE_NAMES := [
	"the plain capture: the result shows on the frame the capsule settles",
	"step 1: the roll is drawn on the settle frame (the pin shows where it landed) and nothing after it changes the result",
	"step 2: the margin becomes 0 to 3 wobbles, with equal pauses",
	"step 3: the pauses between the wobbles grow, and the plush leans in",
	"step 4: a catch clicks, sparkles and calms; an escape pops open on its final wobble",
]

const TICK := preload("res://sounds/tick.wav")
const THUD := preload("res://sounds/thud.wav")
const CLICK := preload("res://sounds/click.wav")
const SHIMMER := preload("res://sounds/shimmer.wav")
const POP := preload("res://sounds/pop.wav")
const DRIZZLE := preload("res://sounds/drizzle.wav")
const BIRDS := preload("res://sounds/birds.wav")

## Seconds for each part of a throw, before the lesson's schedule takes over.
const PREP_SECONDS := 0.3
const WINDUP_SECONDS := 0.3
const FLIGHT_SECONDS := 0.22
const SUCK_SECONDS := 0.36
const GRAVITY := 9.8
const BOUNCE_KEEP := 0.34
const SETTLE_SPEED := 0.6
## How long the capsule keeps the ending to itself before another throw is allowed.
const ENDING_SECONDS := 0.3
## The plush's feet, where the capsule lands, and where the cloud hovers until it is caught (the middle of the puff).
const PLUSH_AT := Scenery.PLUSH_AT
const LANDING_AT := Scenery.LANDING_AT
const HOVER_AT := Vector3(0.42, 0.95, 0.12)
## The capsule hangs this far below the cloud when it reaches it, so the cloud pours into its mouth.
const CATCH_DROP := 0.78
const CLOUD_IN := 0.68
## The capsule is drawn this much bigger than its own measurements, so the glass and the cloud in it read on a phone.
const CAPSULE_SCALE := 1.7
## In the paws the capsule is this share of its full size, so it sits below the plush's face; it swells to full size as it flies.
const HELD_SCALE := 0.46
## The cork rests this far proud of the neck while the cloud pushes on it, and flies off with this speed.
const LOOSE_LIFT := 0.03
const POP_SPEED := Vector3(0.5, 2.7, -0.3)
## The wobble: how far the capsule rocks, in degrees.
const ROCK_DEGREES := 11.0
## Over the head: where a freed cloud settles, above the plush's head, and how big it is there.
const PERCH_ABOVE := Vector3(0.0, 0.2, 0.5)
const PERCH_SCALE := 0.8
const PLUSH_TURN := 12.0

@export var stage: StagedCatch.Stage = StagedCatch.Stage.ENDINGS

var scenery := Scenery.new()
var catcher: Catcher
var capsule := Capsule.new()
var cloud := Raincloud.new()
var glints := Glints.new()
var puffs := Puffs.new()
var hud := Hud.new()
var camera := Camera3D.new()
var guide := Label.new()
var catch := StagedCatch.new()
## Looks only: the sparkles, the tumble of the cork and the lean of a landing. The result never reads it.
var cosmetic := RandomNumberGenerator.new()

var tick_player := AudioStreamPlayer.new()
var thud_player := AudioStreamPlayer.new()
var click_player := AudioStreamPlayer.new()
var shimmer_player := AudioStreamPlayer.new()
var pop_player := AudioStreamPlayer.new()
var drizzle_player := AudioStreamPlayer.new()
var birds_player := AudioStreamPlayer.new()

var phase := Phase.READY
var phase_time := 0.0
var cloud_mode := CloudMode.HOVER
var seed_slot := 0
var ticks := 0
var steps: Array[Dictionary] = []
var step_index := 0
var step_time := 0.0
var wobble_number := 0
var gap_number := 0
var ticked := false
var capsule_velocity := Vector3.ZERO
var bounces := 0
var landed_at := -1.0
var release_at := Vector3.ZERO
var flight_to := Vector3.ZERO
var cloud_from := Vector3.ZERO
var cloud_to := Vector3.ZERO
var cloud_path_time := 0.0
var cloud_path_seconds := 0.5
var cork_free := false
var cork_position := Vector3.ZERO
var cork_velocity := Vector3.ZERO
var cork_spin := Vector3.ZERO
var cork_bounces := 0
var cork_return := 1.0
var result_caught := false
var staged_ending := false
var snap_time := 99.0
var ending_time := 0.0
var drizzle_gain := 0.0
var landing_lean := 0.0
var prep_cloud_scale := 1.0
var cam_position := Vector3.ZERO
var cam_look := Vector3.ZERO
var plush_turn := PLUSH_TURN
var show_guide := true


func _ready() -> void:
	add_child(scenery)
	scenery.build()
	catcher = CATCHER_SCENE.instantiate()
	add_child(catcher)
	catcher.position = PLUSH_AT
	add_child(capsule)
	add_child(cloud)
	add_child(glints)
	add_child(puffs)
	add_child(camera)
	camera.current = true
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_add_guide(layer)
	for pair in [[tick_player, TICK, -4.0], [thud_player, THUD, -6.0], [click_player, CLICK, -2.0], [shimmer_player, SHIMMER, -6.0], [pop_player, POP, -2.0], [drizzle_player, _looped(DRIZZLE), -80.0], [birds_player, _looped(BIRDS), -22.0]]:
		var player: AudioStreamPlayer = pair[0]
		player.stream = pair[1]
		player.volume_db = pair[2]
		add_child(player)
	cosmetic.seed = Scenery.SEED
	reset()
	drizzle_player.play()
	birds_player.play()


## Put the throw back at the start: the capsule in the plush's paws, the cloud hovering, everything quiet.
func reset() -> void:
	ticks = 0
	phase = Phase.READY
	phase_time = 0.0
	catch.stage = stage
	cosmetic.seed = Scenery.SEED
	steps.clear()
	step_index = 0
	step_time = 0.0
	wobble_number = 0
	gap_number = 0
	ticked = false
	bounces = 0
	landed_at = -1.0
	cork_free = false
	cork_return = 1.0
	snap_time = 99.0
	ending_time = 0.0
	drizzle_gain = 0.0
	landing_lean = 0.0
	capsule_velocity = Vector3.ZERO
	glints.reset()
	puffs.reset()
	hud.reset()
	hud.chance = StagedCatch.CATCH_CHANCE
	catcher.reset_pose()
	catcher.enter(Catcher.Pose.READY)
	_stock_props()
	_place_camera()
	_face_camera()
	_update_guide()


## A fresh capsule in the paws and a fresh cloud overhead.
func _stock_props() -> void:
	capsule.reset()
	capsule.scale = Vector3.ONE * CAPSULE_SCALE * HELD_SCALE
	capsule.cork.top_level = false
	capsule.cork.get_parent().remove_child(capsule.cork)
	capsule.body.add_child(capsule.cork)
	capsule.apply()
	cork_free = false
	cloud_mode = CloudMode.HOVER
	cloud.scale = Vector3.ONE
	cloud.rotation = Vector3.ZERO
	cloud.position = HOVER_AT
	cloud.brow = 24.0
	cloud.eyes = 0.8
	cloud.curve = -0.85
	cloud.drizzle = 1.0
	cloud.rain_floor = 0.02
	cloud.rain_radius = 0.17
	cloud.look_at_world(PLUSH_AT + Vector3(0.0, 0.8, 0.5))
	capsule.global_position = _paws_middle()
	_hold_capsule()


## A copy of a recording that plays round and round (its length in samples is half its bytes: 16-bit mono).
func _looped(sound: AudioStreamWAV) -> AudioStreamWAV:
	var copy := sound.duplicate() as AudioStreamWAV
	copy.loop_mode = AudioStreamWAV.LOOP_FORWARD
	copy.loop_end = copy.data.size() / 2
	return copy


## The camera is framed separately for a tall frame and a wide one: the same meadow, a different angle and distance.
func _place_camera() -> void:
	var tall := get_viewport().get_visible_rect().size.x < get_viewport().get_visible_rect().size.y
	hud.anchor = Vector2(0.96, 0.23) if tall else Vector2(0.97, 0.19)
	if cam_position == Vector3.ZERO:
		if tall:
			cam_position = Vector3(-0.12, 0.62, 3.6)
			cam_look = Vector3(-0.12, 0.62, 0.0)
			camera.fov = 38.0
			camera.keep_aspect = Camera3D.KEEP_WIDTH
		else:
			cam_position = Vector3(-0.06, 0.71, 4.35)
			cam_look = Vector3(-0.06, 0.71, 0.0)
			camera.fov = 30.0
			camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.global_position = cam_position
	camera.look_at(cam_look, Vector3.UP)


## The plush faces the way both cameras look down the meadow, turned a little toward the capsule, so its face is always at least
## three-quarters on. The turn does not depend on where the camera is, so a tall frame and a wide one play the same throw.
func _face_camera() -> void:
	catcher.rotation.y = deg_to_rad(plush_turn)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if KEY_STAGES.has(key.keycode):
		stage = KEY_STAGES[key.keycode]
		reset()
	elif KEY_SEEDS.has(key.keycode):
		seed_slot = KEY_SEEDS[key.keycode]
		_update_guide()
	elif key.keycode == KEY_R:
		reset()
	elif key.keycode == KEY_H:
		show_guide = not show_guide
		guide.visible = show_guide
	elif key.keycode == KEY_SPACE:
		_throw()


## Space: throw. A press while a throw is still under way is ignored.
func _throw() -> void:
	if phase != Phase.READY and phase != Phase.DONE:
		return
	catch.stage = stage
	catch.begin(StagedCatch.SEEDS[seed_slot])
	hud.reset()
	thrown.emit(catch.seed_used)
	if phase == Phase.DONE:
		prep_cloud_scale = cloud.scale.x
		_enter(Phase.PREP)
	else:
		_start_windup()


func _enter(next: Phase) -> void:
	phase = next
	phase_time = 0.0


func _start_windup() -> void:
	_enter(Phase.WINDUP)
	catcher.enter(Catcher.Pose.WINDUP)


func _physics_process(delta: float) -> void:
	ticks += 1
	phase_time += delta
	match phase:
		Phase.READY:
			_hold_capsule()
		Phase.PREP:
			_step_prep()
		Phase.WINDUP:
			_step_windup()
		Phase.FLIGHT:
			_step_flight()
		Phase.FALL:
			_step_fall(delta)
		Phase.PLAN:
			_step_plan(delta)
		Phase.ENDING:
			ending_time += delta
			if ending_time >= ENDING_SECONDS:
				_enter(Phase.DONE)
	_step_cork(delta)
	_step_cloud(delta)
	_look()
	catcher.step(delta)
	glints.step(delta)
	puffs.step(delta)
	hud.step(delta)
	capsule.apply()
	_mix(delta)


## The last throw goes away before the next begins: the capsule, the cloud and the cork shrink to nothing, and a fresh capsule
## appears in the paws.
func _step_prep() -> void:
	var along := clampf(phase_time / PREP_SECONDS, 0.0, 1.0)
	var s := 1.0 - ease(along, 2.0)
	capsule.scale = Vector3.ONE * CAPSULE_SCALE * maxf(s, 0.001)
	cloud.scale = Vector3.ONE * maxf(s * prep_cloud_scale, 0.001)
	if along >= 1.0:
		cork_free = false
		_stock_props()
		cloud.scale = Vector3.ONE * 0.001
		_start_windup()


func _hold_capsule() -> void:
	capsule.global_position = _paws_middle() - Vector3(0.0, 0.2, 0.0)
	capsule.rotation = Vector3.ZERO
	capsule.rock(0.0)


func _paws_middle() -> Vector3:
	return (catcher.paw_l.global_position + catcher.paw_r.global_position) * 0.5


## The wind-up: the capsule pops into the paws and goes back, the cloud swells to its full size and notices, and on the swing the
## capsule leaves the paws.
func _step_windup() -> void:
	var pop := clampf(phase_time / 0.14, 0.0, 1.0)
	var s := ease(pop, -2.0) * (1.0 + 0.1 * sin(pop * PI))
	capsule.scale = Vector3.ONE * CAPSULE_SCALE * HELD_SCALE * maxf(s, 0.001)
	cloud.scale = Vector3.ONE * maxf(ease(clampf(phase_time / 0.25, 0.0, 1.0), -2.0), 0.001)
	cloud.eyes = 0.8 + 0.2 * clampf(phase_time / WINDUP_SECONDS, 0.0, 1.0)
	cloud.brow = lerpf(24.0, 6.0, clampf(phase_time / WINDUP_SECONDS, 0.0, 1.0))
	_hold_capsule()
	if phase_time >= WINDUP_SECONDS:
		release_at = capsule.global_position
		flight_to = HOVER_AT - Vector3(0.0, CATCH_DROP, 0.0)
		catcher.enter(Catcher.Pose.THROW)
		_enter(Phase.FLIGHT)


## The capsule flies up to the cloud on a short arc, mouth first; its cork tips out of the way as it nears.
func _step_flight() -> void:
	var along := clampf(phase_time / FLIGHT_SECONDS, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - along, 2.0)
	capsule.global_position = release_at.lerp(flight_to, e) + Vector3.UP * 0.18 * sin(along * PI)
	capsule.rock(sin(along * PI) * 0.12)
	capsule.scale = Vector3.ONE * CAPSULE_SCALE * lerpf(HELD_SCALE, 1.0, ease(along, -1.8))
	var pop := smoothstep(0.35, 1.0, along)
	capsule.cork_lift = 0.1 * pop
	capsule.cork_offset = Vector3(0.14, 0.04, 0.0) * pop
	capsule.cork_tilt = Vector2(0.0, 1.1 * pop)
	cloud.eyes = 1.0
	cloud.brow = lerpf(6.0, -10.0, along)
	cloud.curve = lerpf(-0.85, 0.3, along)
	if along >= 1.0:
		_start_fall()


func _start_fall() -> void:
	catcher.enter(Catcher.Pose.WATCH)
	var from := capsule.global_position
	var vy := 0.9
	var fall_time := (vy + sqrt(vy * vy + 2.0 * GRAVITY * from.y)) / GRAVITY
	var across := Vector2(LANDING_AT.x - from.x, LANDING_AT.z - from.z) / fall_time
	capsule_velocity = Vector3(across.x, vy, across.y)
	bounces = 0
	landed_at = -1.0
	landing_lean = cosmetic.randf_range(-0.07, 0.07)
	cloud_mode = CloudMode.SUCKED
	cloud_from = cloud.global_position
	cloud_path_time = 0.0
	cloud_path_seconds = SUCK_SECONDS
	_enter(Phase.FALL)


## The capsule falls, bounces once and settles; the roll is drawn on the frame it comes to rest.
func _step_fall(delta: float) -> void:
	var position := capsule.global_position
	capsule_velocity.y -= GRAVITY * delta
	position += capsule_velocity * delta
	if position.y <= 0.0:
		position.y = 0.0
		if bounces == 0:
			landed_at = phase_time
			thud_player.play()
			puffs.burst(position + Vector3(0.0, 0.03, 0.0), 3, 0.5, Color(0.84, 0.92, 0.8), 0.15)
		if absf(capsule_velocity.y) < SETTLE_SPEED:
			capsule.global_position = Vector3(position.x, 0.0, position.z)
			capsule.rotation = Vector3.ZERO
			capsule.rock(0.0)
			_settle()
			return
		capsule_velocity.y = -capsule_velocity.y * BOUNCE_KEEP
		capsule_velocity.x *= 0.45
		capsule_velocity.z *= 0.45
		bounces += 1
	capsule.global_position = position
	capsule.rock(landing_lean * (1.0 if bounces == 0 else 0.4))
	if landed_at >= 0.0:
		cork_return = clampf((phase_time - landed_at) / 0.14, 0.0, 1.0)
	else:
		cork_return = 0.0
	var back := ease(cork_return, -1.8)
	capsule.cork_lift = lerpf(0.1, LOOSE_LIFT, back)
	capsule.cork_offset = Vector3(0.14, 0.04, 0.0) * (1.0 - back)
	capsule.cork_tilt = Vector2(0.0, 1.1 * (1.0 - back))


## The capsule is at rest. This is the one frame the result is decided: the lesson rolls, and everything after is read off it.
func _settle() -> void:
	capsule.cork_lift = LOOSE_LIFT
	capsule.cork_offset = Vector3.ZERO
	capsule.cork_tilt = Vector2.ZERO
	cloud_mode = CloudMode.INSIDE
	cloud.rain_floor = capsule.global_position.y + 0.05
	cloud.rain_radius = 0.06
	catch.settle()
	result_caught = catch.caught
	steps = catch.schedule()
	step_index = 0
	step_time = 0.0
	wobble_number = 0
	gap_number = 0
	if stage == StagedCatch.Stage.ROLL:
		hud.roll = catch.roll
	var info := {"seed": catch.seed_used, "roll": catch.roll, "chance": StagedCatch.CATCH_CHANCE, "margin": catch.margin, "wobbles": catch.wobbles, "caught": catch.caught,
			"gaps": steps.filter(func(s: Dictionary) -> bool: return s["kind"] == StagedCatch.Step.GAP).map(func(s: Dictionary) -> float: return s["seconds"]),
			"rng_state": catch.rng.state}
	settled.emit(info)
	_enter(Phase.PLAN)
	_begin_step()


## Run the lesson's schedule: each pause and each wobble in turn, then the ending.
func _begin_step() -> void:
	if step_index >= steps.size():
		_finish()
		return
	var next := steps[step_index]
	step_time = 0.0
	ticked = false
	if next["kind"] == StagedCatch.Step.GAP:
		catcher.enter(Catcher.Pose.QUIET if stage >= StagedCatch.Stage.GAPS else Catcher.Pose.WATCH, next["seconds"], gap_number)
		gap_started.emit(gap_number, next["seconds"])
		gap_number += 1
	else:
		catcher.enter(Catcher.Pose.FLINCH if stage >= StagedCatch.Stage.GAPS else Catcher.Pose.WATCH, steps[maxi(step_index - 1, 0)]["seconds"], maxi(gap_number - 1, 0))
		wobble_number += 1
		wobble_started.emit(wobble_number - 1)


func _step_plan(delta: float) -> void:
	if step_index >= steps.size():
		return
	var current := steps[step_index]
	step_time += delta
	var along := clampf(step_time / float(current["seconds"]), 0.0, 1.0)
	if current["kind"] == StagedCatch.Step.GAP:
		capsule.rock(0.0)
		capsule.cork_lift = LOOSE_LIFT
		capsule.glow = lerpf(capsule.glow, 0.28, 0.2)
		capsule.cork_tilt = Vector2.ZERO
	else:
		# One wobble: the capsule leans onto one edge and comes back, the cork rattles and the seep flares. The tick is the base
		# landing again.
		var side := 1.0 if wobble_number % 2 == 1 else -1.0
		var lean := sin(along * PI)
		capsule.rock(side * deg_to_rad(ROCK_DEGREES) * lean)
		capsule.cork_lift = LOOSE_LIFT + 0.014 * lean
		capsule.cork_tilt = Vector2(0.0, side * 0.16 * lean)
		capsule.glow = 0.28 + 0.6 * lean
		if along >= 1.0 and not ticked:
			ticked = true
			tick_player.pitch_scale = 1.0
			tick_player.play()
		if catch.pops_mid_wobble() and wobble_number == catch.wobbles and along >= StagedCatch.POP_AT:
			_finish()
			return
	if step_time >= float(current["seconds"]):
		step_index += 1
		_begin_step()


## The lesson has nothing more to wait for: show the result.
func _finish() -> void:
	staged_ending = catch.staged_endings()
	result_caught = catch.caught
	hud.show_result(catch.caught)
	if catch.caught:
		_end_catch()
	else:
		_end_escape()
	ending_time = 0.0
	_enter(Phase.ENDING)
	ended.emit(catch.caught, staged_ending)


## A catch. The plain ending seats the cork on the frame; the written one presses it home with a click, sprays sparkles and
## lets the cloud settle into a calm sulk.
func _end_catch() -> void:
	capsule.glow = 0.0
	capsule.cork_tilt = Vector2.ZERO
	capsule.rock(0.0)
	cloud.drizzle = 0.4
	if staged_ending:
		snap_time = 0.0
		click_player.play()
		shimmer_player.play()
		glints.burst(capsule.cork_world() + Vector3(0.0, 0.05, 0.0), 56, 1.5, 0.24)
		catcher.enter(Catcher.Pose.CHEER)
	else:
		capsule.cork_lift = 0.0
		catcher.enter(Catcher.Pose.SMALL_CHEER)


## An escape. The plain ending drops the cork and lets the cloud out; the written one pops the cork off, puffs the cloud out and
## sends it over to rain on the plush's head.
func _end_escape() -> void:
	capsule.glow = 0.0
	capsule.rock(0.0)
	cork_free = true
	var cork_transform := capsule.cork.global_transform
	capsule.cork.top_level = true
	capsule.cork.global_transform = cork_transform
	cork_position = cork_transform.origin
	cork_spin = Vector3(cosmetic.randf_range(-6.0, 6.0), cosmetic.randf_range(-4.0, 4.0), cosmetic.randf_range(-8.0, 8.0))
	cork_bounces = 0
	capsule.cork_offset = Vector3.ZERO
	cloud.drizzle = 1.0
	if staged_ending:
		pop_player.play()
		cork_velocity = POP_SPEED
		puffs.burst(capsule.mouth_world(), 7, 1.0, Color(0.88, 0.9, 0.96), 0.55)
		cloud_mode = CloudMode.PERCH
		cloud_from = cloud.global_position
		cloud_to = _perch_point()
		cloud_path_time = 0.0
		cloud_path_seconds = 0.8
		catcher.enter(Catcher.Pose.RAINED)
	else:
		# The plain escape is instant: the cork leaves the neck on the settle frame, with a kick that shows in the next frame.
		pop_player.play()
		cork_position += Vector3(0.03, 0.06, 0.01)
		cork_velocity = Vector3(0.9, 1.5, 0.2)
		cloud_mode = CloudMode.FREE
		cloud_from = cloud.global_position
		cloud_to = HOVER_AT
		cloud_path_time = 0.0
		cloud_path_seconds = 0.5
		catcher.enter(Catcher.Pose.SHRUG)


func _perch_point() -> Vector3:
	return catcher.global_position + Vector3(0.0, 1.0, 0.0) + PERCH_ABOVE


## The pressed-home cork, and a popped cork on its way down to the grass.
func _step_cork(delta: float) -> void:
	if cork_free:
		cork_velocity.y -= GRAVITY * delta
		cork_position += cork_velocity * delta
		capsule.cork.rotation += cork_spin * delta
		if cork_position.y <= 0.07:
			cork_position.y = 0.07
			if cork_bounces < 2 and absf(cork_velocity.y) > 0.8:
				cork_velocity.y = -cork_velocity.y * 0.35
				cork_velocity.x *= 0.5
				cork_velocity.z *= 0.5
				cork_spin *= 0.4
				cork_bounces += 1
			else:
				cork_velocity = Vector3.ZERO
				cork_spin = Vector3.ZERO
		capsule.cork.global_position = cork_position
	if snap_time < 1.0:
		snap_time += delta
		# The click: the cork goes in past home by a hair, and settles back.
		var along := clampf(snap_time / 0.11, 0.0, 1.0)
		var press := LOOSE_LIFT * (1.0 - ease(along, 2.0)) - 0.007 * sin(clampf(along * 1.6, 0.0, 1.0) * PI) * (1.0 - along * 0.2)
		capsule.cork_lift = maxf(press, -0.007)
		capsule.band_shine = 1.1 * (1.0 - clampf(snap_time / 0.3, 0.0, 1.0))
		if along >= 1.0:
			capsule.cork_lift = 0.0


## Where the cloud is, from what it is doing.
func _step_cloud(delta: float) -> void:
	var camera_yaw := atan2(cam_position.x - cloud.global_position.x, cam_position.z - cloud.global_position.z)
	match cloud_mode:
		CloudMode.HOVER:
			cloud.position = HOVER_AT
			cloud.rotation.y = camera_yaw
		CloudMode.SUCKED:
			cloud_path_time += delta
			var along := clampf(cloud_path_time / cloud_path_seconds, 0.0, 1.0)
			var e := ease(along, 1.8)
			var swirl := (1.0 - e) * 0.16
			var inside := capsule.inside_world()
			var mouth := capsule.mouth_world()
			var spiral := Vector3(cos(along * TAU * 1.5), 0.0, sin(along * TAU * 1.5)) * swirl
			var path := cloud_from.lerp(mouth, minf(e * 1.5, 1.0)).lerp(inside, smoothstep(0.55, 1.0, along))
			cloud.global_position = path + spiral
			var shrink := lerpf(1.0, CLOUD_IN, e)
			cloud.scale = Vector3(shrink * (1.0 - 0.25 * sin(along * PI)), shrink * (1.0 + 0.5 * sin(along * PI)), shrink)
			cloud.rotation = Vector3(0.0, camera_yaw, sin(along * PI) * 0.7)
			cloud.drizzle = 1.0 - e
			cloud.rain_floor = capsule.global_position.y + 0.05
			if along >= 1.0:
				cloud_mode = CloudMode.INSIDE
				cloud.rotation = Vector3(0.0, camera_yaw, 0.0)
		CloudMode.INSIDE:
			cloud.global_position = capsule.inside_world()
			cloud.rotation = Vector3(0.0, camera_yaw, 0.0)
			cloud.scale = Vector3.ONE * CLOUD_IN
			cloud.rain_floor = capsule.global_position.y + 0.05
			_inside_mood()
		CloudMode.FREE, CloudMode.PERCH:
			cloud_path_time += delta
			var along := clampf(cloud_path_time / cloud_path_seconds, 0.0, 1.0)
			var e := 1.0 - pow(1.0 - along, 3.0)
			# The cloud that floats over to rain on the plush goes straight there; an arc would carry it up into the heading zone.
			var arc := Vector3.UP * (0.0 if cloud_mode == CloudMode.PERCH else 0.25) * sin(along * PI)
			var goal := _perch_point() if cloud_mode == CloudMode.PERCH else HOVER_AT
			cloud.global_position = cloud_from.lerp(goal, e) + arc
			var big := PERCH_SCALE if cloud_mode == CloudMode.PERCH else 1.0
			cloud.scale = Vector3.ONE * lerpf(CLOUD_IN, big, e)
			cloud.rotation = Vector3(0.0, camera_yaw, 0.0)
			cloud.eyes = 0.62
			cloud.brow = 8.0
			cloud.curve = 0.55
			if cloud_mode == CloudMode.PERCH:
				cloud.rain_floor = catcher.global_position.y + 0.8
				cloud.rain_radius = 0.16
				cloud.drizzle = smoothstep(0.55, 1.0, along)
			else:
				cloud.rain_floor = 0.02
				cloud.rain_radius = 0.17
	cloud.look_at_world(catcher.global_position + Vector3(0.0, 0.85, 0.2))
	drizzle_gain = move_toward(drizzle_gain, 1.0 if (cloud_mode == CloudMode.PERCH and cloud.drizzle > 0.5) else 0.0, delta * 3.0)
	drizzle_player.volume_db = lerpf(-80.0, -16.0, drizzle_gain)


## The cloud in the jar: surprised as it lands, then pushing at the cork through the pauses, then a calm sulk once caught.
func _inside_mood() -> void:
	if phase == Phase.FALL:
		cloud.eyes = 1.0
		cloud.brow = -6.0
		cloud.curve = 0.1
	elif phase == Phase.PLAN or (phase == Phase.ENDING and not result_caught):
		cloud.eyes = 0.82
		cloud.brow = 30.0
		cloud.curve = -0.95
		cloud.glance = cloud.glance.lerp(Vector2(0.0, 1.0), 0.2)
	else:
		if result_caught:
			cloud.eyes = lerpf(cloud.eyes, 0.5, 0.06)
			cloud.brow = lerpf(cloud.brow, 12.0, 0.06)
			cloud.curve = lerpf(cloud.curve, -0.55, 0.06)


## The plush looks where the action is: at its own paws while it holds the capsule, then at the capsule, and at the cloud when it
## is over its head.
func _look() -> void:
	match phase:
		Phase.READY, Phase.PREP, Phase.WINDUP:
			catcher.look_world = cloud.global_position
		Phase.FLIGHT:
			catcher.look_world = capsule.global_position + Vector3(0.0, 0.3, 0.0)
		_:
			catcher.look_world = capsule.global_position + Vector3(0.0, 0.3, 0.0)
	if cloud_mode == CloudMode.PERCH and phase >= Phase.ENDING:
		catcher.look_world = catcher.global_position + Vector3(0.0, 0.5, 1.5)


func _mix(_delta: float) -> void:
	pass


func _add_guide(layer: CanvasLayer) -> void:
	guide.position = Vector2(6.0, 4.0)
	guide.add_theme_font_size_override(&"font_size", 7)
	guide.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	guide.add_theme_constant_override(&"outline_size", 3)
	layer.add_child(guide)


func _update_guide() -> void:
	guide.text = "Space: throw    0 to 4: add a step    F1 to F8: pick the seed    R: reset    H: hide this\nstage %d  ·  %s\nseed %d (F%d)" % [stage, STAGE_NAMES[stage], StagedCatch.SEEDS[seed_slot], seed_slot + 1]
