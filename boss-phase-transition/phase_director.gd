class_name PhaseDirector
extends Node
## The boss's phases, and the whole lesson. At half health the boss changes phase. In the plain version nothing marks
## it; in the full version five steps do. Press 0 for the plain switch, then 1 to 5 to add each step on top of the one
## before. Every knob is a named constant here, and the randomness is seeded, so a fight is the same every time.
##
##   step 1  timeout    `invulnerable` is set at half health, so a hit does nothing, and a shockwave along the floor
##                      pushes the knight back to a safe distance
##   step 2  refill     the bar climbs back from half to full over a few seconds, in a new colour, and a tone's
##                      pitch_scale rises with it
##   step 3  announce   the camera shudders, the boss flashes and chunks of the floor are thrown up
##   step 4  anger      a new tint, more glow, narrowed eyes and a quicker idle loop
##   step 5  attacks    the state machine's second phase draws on a different list of attacks
##
## The phases are a small state machine (State, below): each ceremony state runs for a set time, then hands over to the
## next step that is switched on, and the last one hands over to FIGHT_TWO. The boss performs whatever attack the
## current list gives it.

enum State { FIGHT_ONE, TIMEOUT, REFILL, ANNOUNCE, ANGER, FIGHT_TWO }

## Which steps each stage key switches on. Stage 0 is the plain switch: the boss quietly starts on its second set of
## attacks at half health, and nothing else changes. Stages 1 to 4 mark the change with one more step each, and the
## boss still fights from its first list afterwards, the same fight with more health. Stage 5 adds the new attacks to
## everything else.
const STAGE_STEPS := {
	0: [&"new_attacks"],
	1: [&"timeout"],
	2: [&"timeout", &"refill"],
	3: [&"timeout", &"refill", &"announce"],
	4: [&"timeout", &"refill", &"announce", &"anger"],
	5: [&"timeout", &"refill", &"announce", &"anger", &"new_attacks"],
}
## What the boss draws its next attack from in each phase. After an attack in the first list it yawns.
const ATTACKS_ONE := [&"slam"]
const ATTACKS_TWO := [&"sweep", &"jump_slam"]
const YAWNS_AFTER := [&"slam"]

const SEED := 20261201
## Health, as a count out of MAX_HEALTH. The fight starts a little above half, and each cut of the sword takes
## HIT_DAMAGE. The phase changes when health falls to PHASE_TWO_AT.
const MAX_HEALTH := 100.0
const START_HEALTH := 58.0
const PHASE_TWO_AT := 50.0
const HIT_DAMAGE := 6.0
## Step one: the timeout lasts this long. The boss stands unhurt for SHOCKWAVE_DELAY, long enough for a cut to bonk off it,
## then the shockwave runs out along the floor and the knight slides back to SAFE_DISTANCE metres from the boss, coming to
## rest there in KNOCKBACK_SECONDS.
const TIMEOUT_SECONDS := 2.0
const SHOCKWAVE_DELAY := 1.0
const SAFE_DISTANCE := 4.6
const KNOCKBACK_SECONDS := 0.65
const SHOCKWAVE_SPEED := 10.0
const SHOCKWAVE_RADIUS := 9.0
## Step two: the refill takes REFILL_SECONDS. The bar's colour crosses over in the first COLOUR_SECONDS, and the
## tone's pitch_scale runs from TONE_PITCH_FROM to TONE_PITCH_TO as the bar climbs.
const REFILL_SECONDS := 2.0
const COLOUR_SECONDS := 0.45
const TONE_PITCH_FROM := 0.75
const TONE_PITCH_TO := 1.6
const TONE_VOLUME_DB := -4.0
const TONE_FADE_SECONDS := 0.2
## Step three: the roar lasts ROAR_SECONDS, and its three effects come one after another: the camera shakes from the
## start for SHAKE_SECONDS, moving up to SHAKE_METRES; at FLASH_AT the boss flashes for FLASH_SECONDS up to FLASH_PEAK; at
## DEBRIS_AT DEBRIS_COUNT chunks are thrown up from the floor behind it.
const ROAR_SECONDS := 1.5
const FLASH_AT := 0.8
const DEBRIS_AT := 1.1
const SHAKE_SECONDS := 0.75
const SHAKE_METRES := 0.1
const FLASH_SECONDS := 0.3
const FLASH_PEAK := 0.7
const DEBRIS_COUNT := 16
const DEBRIS_UP_SPEED := Vector2(6.0, 9.5)
const DEBRIS_OUT_SPEED := Vector2(1.5, 4.5)
const DEBRIS_SIZE := Vector2(0.13, 0.32)
const DEBRIS_RING := Vector2(3.0, 5.2)
const DEBRIS_STAY_SECONDS := 2.6
const DEBRIS_SHRINK_SECONDS := 0.6
const MAX_CLATTERS := 4
## A chunk must have flown this long before touching down counts as a landing.
const LANDING_AFTER_SECONDS := 0.3
## Step four: the anger takes ANGER_SECONDS, one change after another: the tint (with the narrowed eyes) rises over
## TINT_SECONDS, the glow rises over GLOW_SECONDS from GLOW_AT, and the idle loop speeds up over IDLE_SECONDS from
## IDLE_AT, from IDLE_SPEED_ONE to IDLE_SPEED_TWO times the clip's own speed.
const ANGER_SECONDS := 1.8
const TINT_SECONDS := 0.55
const GLOW_AT := 0.6
const GLOW_SECONDS := 0.5
const IDLE_AT := 1.2
const IDLE_SECONDS := 0.5
const GLOW_PEAK := 1.6
const IDLE_SPEED_ONE := 0.5
const IDLE_SPEED_TWO := 1.8
## The knight sees phase two this many seconds into the anger, gulps, and then steps back STEP_BACK metres.
const GULP_AT := 0.9
const STEP_BACK := 0.8
const STEP_BACK_SECONDS := 0.8
## The boss's attacks. A pause between them: after an attack, after a yawn, and before the first attack of phase two.
const ATTACK_PAUSE := 0.45
const OPENING_PAUSE := 0.9
const SLAM_HIT_RADIUS := 1.6
const SLAM_PUSH := 1.4
const SWEEP_REACH := 4.4
const SWEEP_HIT_AT := 0.9
const RING_SPEED := 8.0
const RING_RADIUS := 8.6
const RING_PUSH := 0.9
## The jump slam lands its own ring: a pale double band, unlike the orange single band of the timeout. The leap's
## takeoff is the sweep's whoosh again, higher.
const JUMP_RING_COLOUR := Color(1.0, 0.92, 0.6)
const LEAP_PITCH := 1.5
const LEAP_VOLUME_DB := -8.0
const HIT_VOLUME_DB := -3.0
const BLOCK_PUSH := 0.55

const SOUNDS := {
	&"hit": preload("res://sounds/hit.wav"),
	&"bonk": preload("res://sounds/bonk.wav"),
	&"slam": preload("res://sounds/slam.wav"),
	&"shockwave": preload("res://sounds/shockwave.wav"),
	&"rumble": preload("res://sounds/rumble.wav"),
	&"clatter": preload("res://sounds/clatter.wav"),
	&"sweep": preload("res://sounds/sweep.wav"),
	&"jump_slam": preload("res://sounds/jump_slam.wav"),
	&"gulp": preload("res://sounds/gulp.wav"),
}
const TONE := preload("res://sounds/tone.wav")
const VOLUMES := {
	&"hit": -3.0, &"bonk": -2.0, &"slam": -3.0, &"shockwave": -4.0, &"rumble": -2.0, &"clatter": -10.0, &"sweep": -4.0,
	&"jump_slam": -3.0, &"gulp": -6.0,
}
const DEBRIS_SHADER := preload("res://rock.gdshader")

## A hit landed on the boss: how much it took, and whether the timeout turned it away.
signal boss_hit(damage: float, health: float, blocked: bool)
signal state_changed(from: State, to: State)
signal attack_chosen(kind: StringName, list: Array)
signal debris_launched(index: int, velocity: Vector3)
signal sound(kind: StringName, volume_db: float, pitch: float)
signal knight_hit(source: StringName, blocked: bool)

var stage := 5
var steps: Array = []
var state := State.FIGHT_ONE
var state_time := 0.0
var health := START_HEALTH
## Set for the whole ceremony: a hit that lands while it is set does nothing.
var invulnerable := false
var boss: Boss
var knight: Knight
var bar: BossBar
var floor_body: Node3D
var waves: Array[Shockwave] = []
var rng := RandomNumberGenerator.new()
var fx_rng := RandomNumberGenerator.new()
var sound_rng := RandomNumberGenerator.new()
var tone := AudioStreamPlayer.new()
var tone_pitch := 0.0
var shake_offset := Vector3.ZERO
var shake_time := -1.0
var shake_phase := Vector3.ZERO
var flash_time := -1.0
var debris: Array[RigidBody3D] = []
var debris_age: Array[float] = []
var step_back_in := -1.0
var clatters := 0
var attack_timer := 0.0
var attack: StringName = &""
var last_attack: StringName = &""
## The attacks still to come in this round of the list.
var bag: Array = []
var phase_two := false
var shockwave_done := false
var flash_done := false
var debris_done := false
var gulped := false
var bonk_pulse := 0.0
var sweep_sound := false
var light: OmniLight3D


func _ready() -> void:
	# The tone loops: its import settings say so (forward loop, uncompressed), so its join is the file's own.
	tone.stream = TONE
	add_child(tone)
	for i in 2:
		var wave := Shockwave.new()
		add_child(wave)
		waves.append(wave)


## Start the fight again at this stage: every tween, tone, shake and chunk of debris from the last fight is cleared.
func reset(new_stage: int) -> void:
	stage = new_stage
	steps = STAGE_STEPS[stage]
	state = State.FIGHT_ONE
	state_time = 0.0
	health = START_HEALTH
	invulnerable = false
	phase_two = false
	rng.seed = SEED + stage
	fx_rng.seed = SEED
	sound_rng.seed = SEED + 1
	attack = &""
	last_attack = &""
	bag.clear()
	attack_timer = OPENING_PAUSE
	shockwave_done = false
	flash_done = false
	debris_done = false
	gulped = false
	shake_time = -1.0
	shake_offset = Vector3.ZERO
	flash_time = -1.0
	bonk_pulse = 0.0
	clatters = 0
	tone.stop()
	tone_pitch = 0.0
	for wave in waves:
		wave.stop()
	for chunk in debris:
		if is_instance_valid(chunk):
			chunk.queue_free()
	debris.clear()
	debris_age.clear()
	step_back_in = -1.0
	for child in get_children():
		if child is AudioStreamPlayer and child != tone:
			child.queue_free()
	bar.colour_mix = 0.0
	bar.value = health
	if light != null:
		light.light_energy = 0.0
	boss.reset()
	knight.reset()


func has_step(step: StringName) -> bool:
	return steps.has(step)


## One tick, after the boss and the knight have taken theirs.
func step(delta: float) -> void:
	state_time += delta
	for wave in waves:
		wave.step(delta)
	_resolve_waves()
	match state:
		State.FIGHT_ONE, State.FIGHT_TWO:
			_fight(delta)
		State.TIMEOUT:
			_timeout()
		State.REFILL:
			_refill()
		State.ANNOUNCE:
			_announce()
		State.ANGER:
			_anger()
	_shake(delta)
	_flash(delta)
	_age_debris(delta)
	if step_back_in >= 0.0:
		step_back_in -= delta
		if step_back_in < 0.0:
			knight.step_to(knight.distance + STEP_BACK, STEP_BACK_SECONDS)
	bonk_pulse = move_toward(bonk_pulse, 0.0, delta * 3.0)
	boss.ward = (0.55 + 0.45 * bonk_pulse) if invulnerable else 0.0
	bar.value = health


# ---- the knight's sword ----

## The knight's sword has reached the boss.
func on_knight_cut(_point: Vector3) -> void:
	if invulnerable:
		# The timeout: the hit does nothing. A dull bonk, a shimmer along the boss's edge, and the bar stays put.
		bonk_pulse = 1.0
		_play(&"bonk", _wobble())
		boss_hit.emit(0.0, health, true)
		return
	health = maxf(health - HIT_DAMAGE, 0.0)
	boss.take_hit()
	_play(&"hit", _wobble())
	boss_hit.emit(HIT_DAMAGE, health, false)
	if not phase_two and health <= PHASE_TWO_AT:
		_change_phase()


## Half health: switch to the second phase, through whichever ceremony steps are on.
func _change_phase() -> void:
	phase_two = true
	_next_state(State.FIGHT_ONE)


# ---- the state machine ----

## The step each ceremony state belongs to.
const STATE_STEP := {State.TIMEOUT: &"timeout", State.REFILL: &"refill", State.ANNOUNCE: &"announce", State.ANGER: &"anger"}


## Go to the first state after `from` whose step is on, or to the second phase.
func _next_state(from: State) -> void:
	var next := (from as int) + 1
	while next < State.FIGHT_TWO and not has_step(STATE_STEP[next]):
		next += 1
	_enter(next as State)


func _enter(next: State) -> void:
	var from := state
	state = next
	state_time = 0.0
	invulnerable = next in [State.TIMEOUT, State.REFILL, State.ANNOUNCE, State.ANGER] and has_step(&"timeout")
	attack = &""
	state_changed.emit(from, next)
	match next:
		State.TIMEOUT:
			boss.perform(&"stop")
			shockwave_done = false
		State.REFILL:
			if boss.action != &"stop":
				boss.perform(&"stop")
			tone.volume_db = -60.0
			tone.pitch_scale = TONE_PITCH_FROM
			tone.play()
		State.ANNOUNCE:
			boss.perform(&"roar")
			_start_announce()
		State.ANGER:
			boss.release()
			gulped = false
		State.FIGHT_TWO:
			boss.release()
			attack_timer = OPENING_PAUSE
			if not has_step(&"anger") and not gulped and _marked():
				_gulp()
		State.FIGHT_ONE:
			attack_timer = OPENING_PAUSE


## Whether any step beyond the plain switch is on.
func _marked() -> bool:
	return has_step(&"timeout") or has_step(&"refill") or has_step(&"announce") or has_step(&"anger")


# ---- step one: the timeout ----

func _timeout() -> void:
	if not shockwave_done and state_time >= SHOCKWAVE_DELAY:
		shockwave_done = true
		var wave := waves[0]
		wave.launch(boss.global_position, SHOCKWAVE_SPEED, SHOCKWAVE_RADIUS)
		wave.pushed = false
		_play(&"shockwave")
		_shove_to_safe()
	if state_time >= TIMEOUT_SECONDS:
		_next_state(State.TIMEOUT)


## The knight is thrown clear: its distance runs from where it is to SAFE_DISTANCE and stops exactly there.
func _shove_to_safe() -> void:
	knight.push(maxf(SAFE_DISTANCE, knight.distance), KNOCKBACK_SECONDS)


# ---- step two: the refill ----

func _refill() -> void:
	var u := clampf(state_time / REFILL_SECONDS, 0.0, 1.0)
	var fill := ease(u, -1.5)
	health = lerpf(PHASE_TWO_AT, MAX_HEALTH, fill)
	bar.colour_mix = clampf(state_time / COLOUR_SECONDS, 0.0, 1.0)
	tone_pitch = lerpf(TONE_PITCH_FROM, TONE_PITCH_TO, fill)
	tone.pitch_scale = tone_pitch
	var fade_in := clampf(state_time / TONE_FADE_SECONDS, 0.0, 1.0)
	var fade_out := clampf((REFILL_SECONDS - state_time) / TONE_FADE_SECONDS, 0.0, 1.0)
	tone.volume_db = TONE_VOLUME_DB + linear_to_db(maxf(minf(fade_in, fade_out), 0.001))
	if u >= 1.0:
		tone.stop()
		health = MAX_HEALTH
		_next_state(State.REFILL)


# ---- step three: the announcement ----

func _start_announce() -> void:
	shake_time = 0.0
	shake_phase = Vector3(fx_rng.randf() * TAU, fx_rng.randf() * TAU, fx_rng.randf() * TAU)
	flash_done = false
	debris_done = false
	_play(&"rumble")


func _announce() -> void:
	if not flash_done and state_time >= FLASH_AT:
		flash_done = true
		flash_time = 0.0
	if not debris_done and state_time >= DEBRIS_AT:
		debris_done = true
		_throw_debris()
	if state_time >= ROAR_SECONDS:
		_next_state(State.ANNOUNCE)


## The camera shudders: a quick wobble that dies away. The offset is read by the camera each tick.
func _shake(delta: float) -> void:
	if shake_time < 0.0:
		shake_offset = Vector3.ZERO
		return
	shake_time += delta
	var u := shake_time / SHAKE_SECONDS
	if u >= 1.0:
		shake_time = -1.0
		shake_offset = Vector3.ZERO
		return
	var strength := SHAKE_METRES * (1.0 - u) * (1.0 - u)
	shake_offset = Vector3(sin(shake_time * 61.0 + shake_phase.x), sin(shake_time * 83.0 + shake_phase.y), 0.5 * sin(shake_time * 47.0 + shake_phase.z)) * strength


## The boss's flash: a warm tint that jumps up and dies away fast, so the face is still there under it.
func _flash(delta: float) -> void:
	if flash_time < 0.0:
		boss.flash = 0.0
		return
	flash_time += delta
	var u := flash_time / FLASH_SECONDS
	if u >= 1.0:
		flash_time = -1.0
		boss.flash = 0.0
		return
	boss.flash = FLASH_PEAK * (1.0 - u) * (1.0 - u)


## Chunks of the floor, thrown up from a ring behind the boss and to its sides, away from the camera: never between
## the lens and a face.
func _throw_debris() -> void:
	var material := ShaderMaterial.new()
	material.shader = DEBRIS_SHADER
	for i in DEBRIS_COUNT:
		# The angle spans the half circle behind the boss, from the camera's point of view (-Z): from just right of
		# the boss's side, round the back, to just left of its other side.
		var angle := fx_rng.randf_range(0.12, PI - 0.12)
		var dir := Vector3(cos(angle), 0.0, -sin(angle))
		var radius := fx_rng.randf_range(DEBRIS_RING.x, DEBRIS_RING.y)
		var size := fx_rng.randf_range(DEBRIS_SIZE.x, DEBRIS_SIZE.y)
		var chunk := RigidBody3D.new()
		var rock := MeshInstance3D.new()
		var shape := SphereMesh.new()
		shape.radius = size
		shape.height = size * 2.0 * fx_rng.randf_range(0.6, 0.9)
		shape.radial_segments = 6
		shape.rings = 3
		rock.mesh = shape
		rock.material_override = material
		rock.scale = Vector3(fx_rng.randf_range(0.8, 1.4), 1.0, fx_rng.randf_range(0.8, 1.4))
		chunk.add_child(rock)
		var collider := CollisionShape3D.new()
		var ball := SphereShape3D.new()
		ball.radius = size * 0.9
		collider.shape = ball
		chunk.add_child(collider)
		chunk.mass = 1.0
		var contact := PhysicsMaterial.new()
		contact.bounce = 0.25
		contact.friction = 0.8
		chunk.physics_material_override = contact
		chunk.contact_monitor = true
		chunk.max_contacts_reported = 2
		get_parent().add_child(chunk)
		chunk.global_position = boss.global_position + dir * radius + Vector3(0.0, size, 0.0)
		var velocity := dir * fx_rng.randf_range(DEBRIS_OUT_SPEED.x, DEBRIS_OUT_SPEED.y) + Vector3(0.0, fx_rng.randf_range(DEBRIS_UP_SPEED.x, DEBRIS_UP_SPEED.y), 0.0)
		chunk.linear_velocity = velocity
		chunk.angular_velocity = Vector3(fx_rng.randf_range(-6.0, 6.0), fx_rng.randf_range(-6.0, 6.0), fx_rng.randf_range(-6.0, 6.0))
		chunk.body_entered.connect(_on_chunk_landed.bind(chunk))
		debris.append(chunk)
		debris_age.append(0.0)
		debris_launched.emit(i, velocity)


## A chunk's life: it lies where it falls for DEBRIS_STAY_SECONDS, then shrinks away over DEBRIS_SHRINK_SECONDS and is
## freed. Counted in ticks, so a pause holds it and a reset ends it.
func _age_debris(delta: float) -> void:
	for i in range(debris.size() - 1, -1, -1):
		debris_age[i] += delta
		var left := debris_age[i] - DEBRIS_STAY_SECONDS
		if left >= DEBRIS_SHRINK_SECONDS:
			debris[i].queue_free()
			debris.remove_at(i)
			debris_age.remove_at(i)
		elif left > 0.0:
			debris[i].scale = Vector3.ONE * lerpf(1.0, 0.01, left / DEBRIS_SHRINK_SECONDS)


## A chunk touching something: only counts once it has been in the air, so the shower clatters as it lands and not as it
## leaves the floor, and only the first few chunks do, at their own pitches.
func _on_chunk_landed(_body: Node, chunk: RigidBody3D) -> void:
	var at := debris.find(chunk)
	if clatters >= MAX_CLATTERS or at < 0 or debris_age[at] < LANDING_AFTER_SECONDS or chunk.has_meta(&"clattered"):
		return
	chunk.set_meta(&"clattered", true)
	clatters += 1
	_play(&"clatter", sound_rng.randf_range(0.85, 1.2))


## A little pitch wobble for the sounds that repeat on every cut, so they do not machine-gun.
func _wobble() -> float:
	return sound_rng.randf_range(0.95, 1.05)


# ---- step four: the anger ----

func _anger() -> void:
	var tint := ease(clampf(state_time / TINT_SECONDS, 0.0, 1.0), -1.6)
	var glow := ease(clampf((state_time - GLOW_AT) / GLOW_SECONDS, 0.0, 1.0), -1.6)
	var idle := ease(clampf((state_time - IDLE_AT) / IDLE_SECONDS, 0.0, 1.0), -1.6)
	boss.anger = tint
	boss.glow = glow * GLOW_PEAK
	boss.idle_speed = lerpf(IDLE_SPEED_ONE, IDLE_SPEED_TWO, idle)
	if light != null:
		light.light_energy = glow * 3.0
	if not gulped and state_time >= GULP_AT:
		_gulp()
	if state_time >= ANGER_SECONDS:
		_next_state(State.ANGER)


## The knight sees phase two: it gulps, sweats and steps back.
func _gulp() -> void:
	gulped = true
	knight.gulp()
	_play(&"gulp")
	step_back_in = Knight.GULP_SECONDS


# ---- the fight ----

func _fight(delta: float) -> void:
	if boss.is_busy():
		return
	attack_timer -= delta
	if attack_timer > 0.0:
		return
	var list := _list()
	# The yawn belongs to the lazy list: a boss on its new list has no time for one.
	if last_attack != &"" and YAWNS_AFTER.has(last_attack) and list == ATTACKS_ONE:
		last_attack = &""
		boss.perform(&"yawn")
		attack = &"yawn"
		attack_chosen.emit(&"yawn", list)
		attack_timer = ATTACK_PAUSE
		return
	attack = _draw(list)
	last_attack = attack
	boss.perform(attack)
	attack_chosen.emit(attack, list)
	attack_timer = ATTACK_PAUSE


## The next attack from `list`: every attack on it comes up once, in a seeded random order, before any comes up twice,
## and the same attack never comes twice in a row. So the new set is on show within its first two attacks.
func _draw(list: Array) -> StringName:
	if bag.is_empty():
		bag = list.duplicate()
		for i in range(bag.size() - 1, 0, -1):
			var j := rng.randi() % (i + 1)
			var swap: StringName = bag[i]
			bag[i] = bag[j]
			bag[j] = swap
		if bag.size() > 1 and bag[-1] == last_attack:
			var first: StringName = bag[0]
			bag[0] = bag[-1]
			bag[-1] = first
	return bag.pop_back()


## The list the boss draws from now: the second only in the plain switch or with step five on, once phase two begins.
func _list() -> Array:
	if phase_two and has_step(&"new_attacks"):
		return ATTACKS_TWO
	return ATTACKS_ONE


## The boss's club has landed: a slam, or the jump's slam.
func on_boss_struck(kind: StringName, point: Vector3) -> void:
	if kind == &"jump_slam":
		_play(&"jump_slam")
		var wave := waves[1]
		wave.launch(boss.global_position, RING_SPEED, RING_RADIUS, JUMP_RING_COLOUR, 2)
		wave.pushed = false
	else:
		_play(&"slam")
	var gap := Vector2(knight.global_position.x - point.x, knight.global_position.z - point.z).length()
	if kind != &"jump_slam" and gap <= SLAM_HIT_RADIUS:
		_hit_knight(&"slam", SLAM_PUSH)


## A sweep: the whoosh as the body starts to turn, and, at its midpoint, the club comes round: the knight is hit if it
## stands inside the club's reach.
func on_boss_action_time() -> void:
	if boss.action == &"jump_slam":
		if not sweep_sound and boss.action_time >= Boss.JUMP_FROM:
			sweep_sound = true
			_play(&"sweep", LEAP_PITCH, LEAP_VOLUME_DB)
		return
	if boss.action != &"sweep":
		sweep_sound = false
		return
	if not sweep_sound and boss.action_time >= Boss.SWEEP_SPIN_FROM:
		sweep_sound = true
		_play(&"sweep")
	if not boss.struck_already and boss.action_time >= SWEEP_HIT_AT:
		boss.struck_already = true
		if knight.distance <= SWEEP_REACH:
			_hit_knight(&"sweep", SLAM_PUSH + 0.4)


func _resolve_waves() -> void:
	for wave in waves:
		if wave.alive and not wave.pushed and wave != waves[0] and wave.radius >= knight.distance - 0.1:
			wave.pushed = true
			_hit_knight(&"ring", RING_PUSH)


## The knight takes a hit from `source`: shoved back along the line, or, with the shield up, only a little.
func _hit_knight(source: StringName, shove: float) -> void:
	var blocked := knight.guarding
	if blocked:
		knight.block()
		knight.push(knight.distance + BLOCK_PUSH, 0.3)
	else:
		knight.push(knight.distance + shove, 0.45)
	knight_hit.emit(source, blocked)


# ---- sounds ----

func _play(kind: StringName, pitch := 1.0, volume_db := NAN) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = SOUNDS[kind]
	player.volume_db = VOLUMES[kind] if is_nan(volume_db) else volume_db
	player.pitch_scale = pitch
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)
	sound.emit(kind, player.volume_db, pitch)
