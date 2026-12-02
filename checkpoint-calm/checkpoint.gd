class_name Checkpoint
extends Node3D
## The lesson: a checkpoint that lets the player breathe. An Area3D on the landing saves the game when the plush runs in. In the plain version
## (stage 0) that is all that happens, and the player cannot tell: the music stays at full action, the lantern stays dark, health stays down and
## nothing is shown. Four tricks add one thing each, on top of the ones before, and they make the save felt:
##
##   1  the music   the action layers (drums and lead) sit on their own audio bus and are faded down with AudioServer.set_bus_volume_db,
##                  leaving the drone on its own bus
##   2  a light     the lantern bursts alight and settles to a steady glow that stays lit for the rest of the run
##   3  health      the health bar sweeps from where it is to full in one smooth tween, with a soft chime
##   4  a signal    a small saved icon fades in, lingers for a few seconds and fades out
##
## Press 0 for the plain version and 1 to 4 to turn the tricks on in that order. Every knob is a const.

signal saved
signal calm_changed(value: float)

# ---- trick 1: the music ----
const ACTION_BUS := &"Action"
const DRONE_BUS := &"Drone"
## How long the action bus takes to fade out, and how far it falls before it is muted. The fall is even in decibels, so the drop is heard across the whole
## fade; the floor is so far down that muting there is silent, and the fade is continuous to the end.
const FADE_SECONDS := 2.6
const FADE_FLOOR_DB := -60.0
## How loud each layer plays, in decibels.
const DRUMS_DB := -3.0
const LEAD_DB := -9.0
const DRONE_DB := -4.0
# ---- trick 2: the lantern ----
## The lantern light's energy while it is dark, at its burst and once it has settled, and how long it takes to rise and to settle.
const LANTERN_DARK := 0.0
const LANTERN_BURST := 6.5
const LANTERN_GLOW := 2.4
const BURST_RISE_SECONDS := 0.3
const BURST_SETTLE_SECONDS := 1.1
const LANTERN_RANGE := 7.0
## How much warm fill the lantern gives the plush at full glow (its shader adds it to the light on the plush).
const FILL := 0.75
# ---- trick 3: health ----
const SWEEP_SECONDS := 1.3
# ---- trick 4: the saved icon ----
const ICON_FADE_IN_SECONDS := 0.45
const ICON_HOLD_SECONDS := 3.5
const ICON_FADE_OUT_SECONDS := 0.8
# ---- when each trick starts after the plush crosses the landing's edge, in seconds ----
const MUSIC_AT := 0.0
const LANTERN_AT := 0.4
const HEALTH_AT := 1.3
const ICON_AT := 2.6
# ---- how calm the plush feels: each trick that has fired adds this much, and it eases to the total over this long ----
const CALM_PER_TRICK := 0.25
const CALM_SECONDS := 2.2

var stage := 0
var course: Course
var runner: Runner
var hud: Hud
var area := Area3D.new()
var lantern := OmniLight3D.new()
var sparks := GPUParticles3D.new()
var drums := AudioStreamPlayer.new()
var lead := AudioStreamPlayer.new()
var drone := AudioStreamPlayer.new()
var whoomph := AudioStreamPlayer.new()
var chime := AudioStreamPlayer.new()
var action_bus := -1
var drone_bus := -1
## True once the plush has crossed into the landing, and where it stood: this is the save.
var is_saved := false
var saved_at := Vector3.ZERO
var lit := false
var lantern_energy := 0.0
## How calm the plush is, 0 to 1: what the tricks that have fired add up to, eased.
var calm := 0.0
var calm_target := 0.0
var clock := 0.0
## Every tween this lesson has running, so a reset can stop them all.
var tweens: Array[Tween] = []


func _ready() -> void:
	action_bus = AudioServer.get_bus_index(ACTION_BUS)
	drone_bus = AudioServer.get_bus_index(DRONE_BUS)
	_make_area()
	_make_lantern()
	_make_music()
	for pair in [[whoomph, "res://sounds/whoomph.wav", -3.0], [chime, "res://sounds/chime.wav", -4.0]]:
		var player: AudioStreamPlayer = pair[0]
		player.stream = load(pair[1])
		player.volume_db = pair[2]
		player.bus = &"Effects"
		add_child(player)
	reset()


## Start the run over: nothing saved, the lantern dark, the action layers back at full, the music playing from its first beat.
func reset() -> void:
	for tween in tweens:
		if tween.is_valid():
			tween.kill()
	tweens.clear()
	is_saved = false
	lit = false
	clock = 0.0
	calm = 0.0
	calm_target = 0.0
	_set_lantern(LANTERN_DARK)
	sparks.emitting = false
	AudioServer.set_bus_volume_db(action_bus, 0.0)
	AudioServer.set_bus_mute(action_bus, false)
	AudioServer.set_bus_volume_db(drone_bus, 0.0)
	_restart_music()


## The player died or fell back: run it again from the start. A lit lantern stays lit and the save is armed again, so the next arrival plays the tricks again.
func respawn() -> void:
	is_saved = false
	for tween in tweens:
		if tween.is_valid():
			tween.kill()
	tweens.clear()
	calm = 0.0
	calm_target = 0.0
	if lit: _set_lantern(LANTERN_GLOW)  # a burst cut short by the respawn would leave the lantern part way up
	hud.hide_saved()
	AudioServer.set_bus_volume_db(action_bus, 0.0)
	AudioServer.set_bus_mute(action_bus, false)
	_restart_music()


## Stop every sound. The audio thread frees a stopped playback a moment later, so a game that quits right away leaves the engine holding the playbacks of the
## looping music (the exit warns "resources still in use"); main.gd calls this when the window is closed and waits a moment before it quits.
func silence() -> void:
	for player: AudioStreamPlayer in [drums, lead, drone, chime, whoomph]:
		player.stop()


func _physics_process(delta: float) -> void:
	clock += delta
	calm = move_toward(calm, calm_target, delta / CALM_SECONDS)
	calm_changed.emit(calm)


## All three layers start on the same tick, so they stay in step for as long as they play.
## Start the three layers on the same tick, from their first sample. A layer that is already playing is sought back to the start rather than stopped and
## played again: playing a looping stream a second time leaves the engine holding the first playback at exit.
func _restart_music() -> void:
	for player in [drums, lead, drone]:
		if player.playing:
			player.seek(0.0)
		else:
			player.play()


# ---- the save ----
func _on_body(body: Node3D) -> void:
	if body != runner or is_saved:
		return
	# Only the plush's real arrival counts: it has to be inside the landing, not still at the physics origin on the first tick.
	if Vector2(runner.global_position.x - Course.LANDING_AT.x, runner.global_position.z - Course.LANDING_AT.z).length() > Course.LANDING_RADIUS + 0.3:
		return
	is_saved = true
	saved_at = runner.global_position
	saved.emit()
	if stage >= 1:
		_later(MUSIC_AT, _calm_music)
	if stage >= 2:
		_later(LANTERN_AT, _light_lantern)
	if stage >= 3:
		_later(HEALTH_AT, _refill_health)
	if stage >= 4:
		_later(ICON_AT, _show_saved)


## Run `what` after `seconds`, on a tween the lesson can stop.
func _later(seconds: float, what: Callable) -> void:
	var tween := create_tween()
	tweens.append(tween)
	tween.tween_interval(seconds)
	tween.tween_callback(what)


# ---- trick 1 ----
## Fade the action bus down and leave the drone: the drums and the lead go quiet, the drone plays on.
func _calm_music() -> void:
	calm_target += CALM_PER_TRICK
	var tween := create_tween()
	tweens.append(tween)
	tween.tween_method(_set_action_fade, 0.0, 1.0, FADE_SECONDS)


func _set_action_fade(t: float) -> void:
	var db := lerpf(0.0, FADE_FLOOR_DB, t)
	AudioServer.set_bus_volume_db(action_bus, db)
	AudioServer.set_bus_mute(action_bus, t >= 1.0)


# ---- trick 2 ----
## The lantern bursts alight, then settles to a steady glow. Nothing turns it off again.
func _light_lantern() -> void:
	calm_target += CALM_PER_TRICK
	if lit:
		return
	lit = true
	whoomph.play()
	sparks.restart()
	sparks.emitting = true
	var tween := create_tween()
	tweens.append(tween)
	tween.tween_method(_set_lantern, LANTERN_DARK, LANTERN_BURST, BURST_RISE_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_method(_set_lantern, LANTERN_BURST, LANTERN_GLOW, BURST_SETTLE_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _set_lantern(energy: float) -> void:
	lantern_energy = energy
	lantern.light_energy = energy
	var share := energy / LANTERN_BURST
	course.glass_material.emission_energy_multiplier = energy * 0.55
	course.flame_material.albedo_color = Color(1.0, 0.82, 0.5).lerp(Color(0.25, 0.2, 0.18), 1.0 - clampf(share * 2.5, 0.0, 1.0))
	course.halo_material.albedo_color = Color(1.0, 0.62, 0.25, clampf(share * 0.9, 0.0, 1.0))
	course.halo.scale = Vector3.ONE * (0.5 + 2.2 * share)
	RenderingServer.global_shader_parameter_set(&"lantern_fill", FILL * clampf(energy / LANTERN_GLOW, 0.0, 1.4))


# ---- trick 3 ----
## The health sweeps to full in one smooth tween, and a soft chime plays on it.
func _refill_health() -> void:
	calm_target += CALM_PER_TRICK
	chime.play()
	var tween := create_tween()
	tweens.append(tween)
	tween.tween_property(runner, "health", 1.0, SWEEP_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


# ---- trick 4 ----
## The saved icon fades in, stays for a few seconds and fades out.
func _show_saved() -> void:
	calm_target += CALM_PER_TRICK
	hud.show_saved(ICON_FADE_IN_SECONDS, ICON_HOLD_SECONDS, ICON_FADE_OUT_SECONDS)


# ---- building the pieces ----
func _make_area() -> void:
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = Course.LANDING_RADIUS
	cylinder.height = 2.0
	shape.shape = cylinder
	area.add_child(shape)
	area.position = Course.LANDING_AT + Vector3(0.0, 1.0, 0.0)
	area.body_entered.connect(_on_body)
	add_child(area)


func _make_lantern() -> void:
	lantern.position = Course.LANTERN_AT
	lantern.omni_range = LANTERN_RANGE
	lantern.omni_attenuation = 1.6
	lantern.light_color = Color("#ffb45c")
	lantern.shadow_enabled = true
	lantern.shadow_blur = 1.5
	lantern.light_energy = 0.0
	add_child(lantern)
	RenderingServer.global_shader_parameter_set(&"lantern_pos", Course.LANTERN_AT)
	# A few soft embers that rise off the lantern as it bursts on. Seeded, with no turbulence, so every run is the same.
	sparks.position = Course.LANTERN_AT
	sparks.amount = 14
	sparks.lifetime = 1.8
	sparks.one_shot = true
	sparks.explosiveness = 0.7
	sparks.emitting = false
	sparks.fixed_fps = 60
	sparks.use_fixed_seed = true
	sparks.seed = 11
	sparks.visibility_aabb = AABB(Vector3(-1.5, -1.0, -1.5), Vector3(3.0, 4.0, 3.0))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.12
	process.direction = Vector3.UP
	process.spread = 55.0
	process.initial_velocity_min = 0.4
	process.initial_velocity_max = 1.1
	process.gravity = Vector3(0.0, 0.25, 0.0)
	process.scale_min = 0.5
	process.scale_max = 1.0
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.12, 0.7, 1.0])
	gradient.colors = PackedColorArray([Color(1.0, 0.8, 0.45, 0.0), Color(1.0, 0.78, 0.4, 0.85), Color(1.0, 0.55, 0.2, 0.5), Color(0.9, 0.3, 0.1, 0.0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = gradient
	process.color_ramp = ramp
	sparks.process_material = process
	var quad := QuadMesh.new()
	quad.size = Vector2(0.07, 0.07)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = course.halo_material.albedo_texture
	m.disable_fog = true
	quad.material = m
	sparks.draw_pass_1 = quad
	add_child(sparks)


func _make_music() -> void:
	for row in [[drums, "res://sounds/drums.wav", ACTION_BUS, DRUMS_DB], [lead, "res://sounds/lead.wav", ACTION_BUS, LEAD_DB], [drone, "res://sounds/drone.wav", DRONE_BUS, DRONE_DB]]:
		var player: AudioStreamPlayer = row[0]
		player.stream = load(row[1])
		player.bus = row[2]
		player.volume_db = row[3]
		add_child(player)
