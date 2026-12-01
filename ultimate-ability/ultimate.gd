class_name Ultimate
extends Node
## The lesson. A long-cooldown, big-damage spell that looks like every other spell, given a moment in five steps. Press 0 for the
## plain cast, then 1 to 5 to turn each step on, each one on top of the one before. Every knob is a named constant here and
## every random number is seeded, so a cast is the same every time.
##
##   step 1  GATHER   the caster gathers energy for a second: soft motes flow in from a shell round it and a tone climbs
##   step 2  DARKEN   the sky, the ambient light and the scene lights go down while the caster keeps its own light
##   step 3  SLOW     for the last half second of the gather, Engine.time_scale drops; the caster's PlushMotion divides it back
##                    out of its delta, so only the world slows
##   step 4  PUSH     Camera3D.fov narrows through the gather, then widens past its resting value on release and settles
##   step 5  RELEASE  a bright pulse, a wave that crosses every edge, a long tremor, a sound from every speaker, and the
##                    trainees blown onto their backs
##
## There are no timers and no tweens in the gather: it is one clock, `gather_clock`, that counts real seconds (the engine's
## scaled delta divided by Engine.time_scale), and everything in it is a function of that clock. A held tree stops the clock,
## and a reset has nothing left running to cancel.

signal gather_started
signal slowed
signal released
signal impact_landed

enum Stage { PLAIN, GATHER, DARKEN, SLOW, PUSH, RELEASE }

const CAST_SOUND := preload("res://sounds/cast_small.wav")
const TONE_SOUND := preload("res://sounds/charge_tone.wav")
const BOOM_SOUND := preload("res://sounds/release_boom.wav")
const RUMBLE_SOUND := preload("res://sounds/rumble.wav")
const WAVE_SOUND := preload("res://sounds/wave_whoosh.wav")

## Step one: how long the gather lasts, in real seconds, and the pitch_scale the tone climbs from and to.
const GATHER_SECONDS := 1.0
const TONE_PITCH_FROM := 0.7
const TONE_PITCH_TO := 2.0
## Step two: how long the darkening takes to come on, and how long the light takes to come back after the release.
const DARKEN_SECONDS := 0.45
const LIGHTS_BACK_SECONDS := 0.9
## Step three: Engine.time_scale for the last SLOW_SECONDS of the gather.
const SLOW_SCALE := 0.3
const SLOW_SECONDS := 0.5
## Step four: the field of view as a share of its resting value. It narrows to PUSH_FOV through the gather, snaps wide to
## PULL_FOV on release and settles back to 1.
const PUSH_FOV := 0.84
const PULL_FOV := 1.16
const PULL_SECONDS := 0.22
const SETTLE_SECONDS := 1.0
## Step five: the pulse ramps up over several frames (so it is not a flash), and falls away. The wave grows for WAVE_SECONDS.
const PULSE_RAMP_SECONDS := 0.22
const PULSE_FALL_SECONDS := 0.55
const PULSE_PEAK := 0.42
const WAVE_SECONDS := 1.05
const WAVE_WIDTH := 0.085
const TREMOR_SECONDS := 2.4
const TREMOR_METRES := 0.07
const TREMOR_ROLL_DEGREES := 0.8
const TREMOR_HZ := Vector2(14.0, 11.0)
## The plain cast fires this long after the press, and the full one this long after the thrust starts.
const PLAIN_IMPACT_SECONDS := 0.14
const THRUST_TO_IMPACT_SECONDS := 0.16
## The trainees are blown one after another, this far apart.
const BLOW_STAGGER_SECONDS := 0.07
## How long a cast stays "busy": a new press is ignored until then.
const AFTERMATH_SECONDS := 4.4
const PLAIN_AFTERMATH_SECONDS := 2.6
## The volumes the sounds play at.
const CAST_DB := -6.0
const TONE_DB := -8.0
const BOOM_DB := -2.0
const RUMBLE_DB := -7.0
const WAVE_DB := -10.0

@export var stage: Stage = Stage.RELEASE

var moor: Moor
var camera: Camera3D
var caster: Caster
var trainees: Array[Trainee] = []
var scenery: Scenery
var hud: Hud
var fx: ScreenFx
var charge: Motes
var sparks: Motes
var cast_player := AudioStreamPlayer.new()
var tone_player := AudioStreamPlayer.new()
var boom_player := AudioStreamPlayer.new()
var rumble_player := AudioStreamPlayer.new()
var wave_player := AudioStreamPlayer.new()

var busy := false
var gathering := false
## Real seconds into the gather. Counts the engine's scaled delta divided by Engine.time_scale.
var gather_clock := 0.0
var thrusting := false
var impact_clock := 0.0
var released_at := -1.0
var release_clock := -1.0
var impacted := false
var impact_time := -1.0
var fov_rest := 40.0
var fov_multiplier := 1.0
var cam_rest := Transform3D.IDENTITY
var dark_at_release := 0.0
var is_slowed := false
var tremor_offset := Vector2.ZERO
var tremor_roll := 0.0
var tone_pitch := 0.0
var last_real_delta := 0.0
var wave_final := 1.0


func _ready() -> void:
	for player: AudioStreamPlayer in [cast_player, tone_player, boom_player, rumble_player, wave_player]:
		add_child(player)
	cast_player.stream = CAST_SOUND
	cast_player.volume_db = CAST_DB
	tone_player.stream = TONE_SOUND
	tone_player.volume_db = TONE_DB
	boom_player.stream = BOOM_SOUND
	boom_player.volume_db = BOOM_DB
	rumble_player.stream = RUMBLE_SOUND
	rumble_player.volume_db = RUMBLE_DB
	wave_player.stream = WAVE_SOUND
	wave_player.volume_db = WAVE_DB


## Start over: every clock back to zero, the world back to normal speed, the light and the field of view at rest. There is
## nothing to cancel, because nothing in the lesson runs on a timer or a tween.
func reset() -> void:
	busy = false
	gathering = false
	gather_clock = 0.0
	thrusting = false
	impact_clock = 0.0
	released_at = -1.0
	release_clock = -1.0
	impacted = false
	impact_time = -1.0
	is_slowed = false
	Engine.time_scale = 1.0
	fov_rest = camera.fov
	fov_multiplier = 1.0
	cam_rest = camera.global_transform
	scenery.dark = 0.0
	dark_at_release = 0.0
	tremor_offset = Vector2.ZERO
	tremor_roll = 0.0
	fx.reset()
	charge.reset()
	sparks.reset()
	hud.reset()
	for player: AudioStreamPlayer in [cast_player, tone_player, boom_player, rumble_player, wave_player]:
		player.stop()
	caster.reset_pose()
	for trainee in trainees:
		trainee.reset_pose()


func _exit_tree() -> void:
	# Never leave the game slowed behind us.
	Engine.time_scale = 1.0


## The cast. Stage 0 is the plain spell: it fires at once with a small effect. From stage 1 the caster gathers first.
func cast() -> void:
	if busy:
		return
	busy = true
	# A new cast starts clean: the last one's impact, release and aftermath clocks must not carry over, and trainees still down
	# from the last blow are back on their feet.
	impacted = false
	impact_time = -1.0
	release_clock = -1.0
	thrusting = false
	for trainee in trainees:
		if trainee.state >= Trainee.State.BLOWN:
			trainee.reset_pose()
	if stage >= Stage.GATHER:
		gathering = true
		gather_clock = 0.0
		caster.begin_gather()
		tone_pitch = TONE_PITCH_FROM
		tone_player.pitch_scale = tone_pitch
		tone_player.volume_db = TONE_DB
		tone_player.play()
		gather_started.emit()
	else:
		caster.cast_plain()
		thrusting = true
		impact_clock = 0.0
		released_at = 0.0


## A frame's real seconds: the engine's scaled delta with Engine.time_scale divided back out. The gather's clock and the caster
## both run on this, so only the world slows in step three.
static func real_seconds(scaled_delta: float) -> float:
	return scaled_delta / maxf(Engine.time_scale, 0.001)


## Called every frame by the moor, before the characters are stepped. It is not a `_process` of its own, so the moor decides the
## order: the lesson sets what the characters should do, then they do it. `real` is the frame's real time: the engine's scaled
## delta divided by the scale the frame began with, so the gather's clock does not slow with the world.
func advance(real: float) -> void:
	last_real_delta = real
	if gathering:
		_gather(real)
	if thrusting:
		_thrust(real)
	if release_clock >= 0.0:
		release_clock += real
	if impacted:
		impact_time += real
		_aftermath(real)
		if impact_time >= (AFTERMATH_SECONDS if stage >= Stage.RELEASE else PLAIN_AFTERMATH_SECONDS):
			busy = false
	_camera(real)


## Steps one to four, as functions of the gather clock.
func _gather(real: float) -> void:
	gather_clock += real
	var p := clampf(gather_clock / GATHER_SECONDS, 0.0, 1.0)
	caster.gather_progress = p
	caster.charge = p
	# Step one: the motes flow in toward the orb, and the tone climbs.
	charge.intensity = smoothstep(0.0, 0.25, p)
	charge.centre = caster.global_position + Vector3(0.0, 1.0, 0.0)
	charge.target = caster.orb_world()
	tone_pitch = lerpf(TONE_PITCH_FROM, TONE_PITCH_TO, p * p * (3.0 - 2.0 * p))
	tone_player.pitch_scale = tone_pitch
	for trainee in trainees:
		trainee.fear = smoothstep(0.1, 0.6, p)
	# Step two: the moor goes dark while the caster keeps its own light.
	if stage >= Stage.DARKEN:
		var d := clampf(gather_clock / DARKEN_SECONDS, 0.0, 1.0)
		scenery.dark = d * d * (3.0 - 2.0 * d)
	# Step three: for the last SLOW_SECONDS of the gather the world runs at SLOW_SCALE.
	if stage >= Stage.SLOW and not is_slowed and gather_clock >= GATHER_SECONDS - SLOW_SECONDS:
		is_slowed = true
		Engine.time_scale = SLOW_SCALE
		slowed.emit()
	# Step four: the field of view narrows (see _camera).
	if gather_clock >= GATHER_SECONDS:
		_release()


## The gather is over: the world is back at full speed and the caster thrusts.
func _release() -> void:
	gathering = false
	is_slowed = false
	Engine.time_scale = 1.0
	dark_at_release = scenery.dark
	thrusting = true
	impact_clock = 0.0
	release_clock = 0.0
	released_at = 0.0
	caster.thrust()
	tone_player.volume_db = TONE_DB - 12.0
	released.emit()


func _thrust(real: float) -> void:
	impact_clock += real
	var wait := THRUST_TO_IMPACT_SECONDS if stage >= Stage.GATHER else PLAIN_IMPACT_SECONDS
	if impact_clock >= wait and not impacted:
		_impact()


## The spell lands. The plain cast does a little; the full one does everything in step five.
func _impact() -> void:
	impacted = true
	thrusting = false
	impact_time = 0.0
	tone_player.stop()
	charge.intensity = 0.0
	hud.number_from = _number_point()
	hud.cast()
	sparks.burst(caster.orb_world(), 0.5)
	if stage >= Stage.RELEASE:
		boom_player.play()
		rumble_player.play()
		wave_player.play()
		var centre_uv := _caster_uv()
		var size := get_viewport().get_visible_rect().size
		fx.aim(centre_uv, size.x / size.y, WAVE_WIDTH)
		wave_final = fx.wave_final_radius
		# Each trainee is thrown its own way (the moor's staging says which), so they land spread out and none hides another.
		for i in trainees.size():
			trainees[i].blow(float(i) * BLOW_STAGGER_SECONDS, moor.stage_blows[i], moor.stage_lying_yaws[i])
	else:
		cast_player.play()
		for i in trainees.size():
			if stage >= Stage.GATHER:
				trainees[i].stagger()
			else:
				trainees[i].flinch()
	impact_landed.emit()


func _aftermath(real: float) -> void:
	# The light comes back after the release (step two).
	if stage >= Stage.DARKEN:
		var t := clampf(impact_time / LIGHTS_BACK_SECONDS, 0.0, 1.0)
		scenery.dark = dark_at_release * (1.0 - t * t * (3.0 - 2.0 * t))
	if stage >= Stage.RELEASE:
		# The pulse ramps up over several frames, so it is a swell and not a flash, then falls away.
		var ramp := smoothstep(0.0, PULSE_RAMP_SECONDS, impact_time)
		var fall := exp(-maxf(impact_time - PULSE_RAMP_SECONDS, 0.0) / (PULSE_FALL_SECONDS * 0.5))
		fx.set_pulse(PULSE_PEAK * ramp * fall)
		# The wave grows from the caster until it has crossed every edge; it fades only once it is past them.
		var w := clampf(impact_time / WAVE_SECONDS, 0.0, 1.0)
		var radius := wave_final * (1.0 - pow(1.0 - w, 2.2))
		var strength := 1.0 - smoothstep(0.75, 1.0, w)
		fx.set_wave(radius, strength)
	else:
		# Without step five the trainees' fear drains away.
		for trainee in trainees:
			trainee.fear = maxf(trainee.fear - real / 0.5, 0.0)


## Step four and the tremor: the camera's field of view and its small shake, as functions of the clocks.
func _camera(_real: float) -> void:
	var m := 1.0
	if stage >= Stage.PUSH:
		if gathering:
			var p := clampf(gather_clock / GATHER_SECONDS, 0.0, 1.0)
			m = lerpf(1.0, PUSH_FOV, p * p * (3.0 - 2.0 * p))
		elif release_clock >= 0.0:
			var t := release_clock
			if t < PULL_SECONDS:
				var k := t / PULL_SECONDS
				m = lerpf(PUSH_FOV, PULL_FOV, 1.0 - pow(1.0 - k, 3.0))
			else:
				var k := clampf((t - PULL_SECONDS) / SETTLE_SECONDS, 0.0, 1.0)
				m = lerpf(PULL_FOV, 1.0, k * k * (3.0 - 2.0 * k))
	fov_multiplier = m
	camera.fov = fov_rest * m
	tremor_offset = Vector2.ZERO
	tremor_roll = 0.0
	if stage >= Stage.RELEASE and impacted and impact_time < TREMOR_SECONDS:
		var t := impact_time
		var envelope := pow(1.0 - t / TREMOR_SECONDS, 2.0)
		var wobble := Vector2(
				sin(t * TAU * TREMOR_HZ.x + 0.3) * 0.7 + sin(t * TAU * TREMOR_HZ.x * 1.7 + 1.1) * 0.3,
				sin(t * TAU * TREMOR_HZ.y + 2.0) * 0.7 + sin(t * TAU * TREMOR_HZ.y * 1.6) * 0.3)
		tremor_offset = wobble * TREMOR_METRES * envelope
		tremor_roll = sin(t * TAU * 9.0) * TREMOR_ROLL_DEGREES * envelope
	var basis := cam_rest.basis
	var aim_weight := clampf((1.0 - m) / (1.0 - PUSH_FOV), 0.0, 1.0)
	if aim_weight > 0.0:
		var aim := moor.cam_look.lerp(caster.global_position + Vector3(0.0, 1.1, 0.0), moor.push_aim * aim_weight)
		basis = Basis.looking_at(aim - cam_rest.origin, Vector3.UP)
	var shaken := Transform3D(basis * Basis(Vector3(0.0, 0.0, 1.0), deg_to_rad(tremor_roll)), cam_rest.origin + basis.x * tremor_offset.x + basis.y * tremor_offset.y)
	camera.global_transform = shaken


## Where the damage number floats up from: above the trainees' heads, in the UI's own pixels.
func _number_point() -> Vector2:
	var centre := Vector3.ZERO
	for trainee in trainees:
		centre += trainee.home
	centre /= float(trainees.size())
	return camera.unproject_position(centre + Vector3(0.0, 2.0, 0.0))


func _caster_uv() -> Vector2:
	var size := get_viewport().get_visible_rect().size
	var at := camera.unproject_position(caster.orb_world())
	return Vector2(at.x / size.x, at.y / size.y)
