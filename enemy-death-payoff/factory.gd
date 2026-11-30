extends Node3D
## A plush in a hard hat, a row of wary plush factory rejects and one giant reject, on a toy
## factory floor after hours. Each stage adds one beat of a kill's payoff to the last, so the
## same swing goes from an enemy that simply vanishes to one that swells, holds, breaks into
## pieces of itself and leaves the room ringing. Everything the demo's script talks about is a
## constant here.

enum Stage { VANISH, WARNING, HOLD, BREAK, IMPACT, BOSS }

const Props := preload("res://props.gd")
const Looks := preload("res://looks.gd")
const PLUSH_SCENE := preload("res://plush.tscn")
const PIECES := preload("res://plush/plush_pieces.glb")
const BONK := preload("res://sounds/mallet_bonk.wav")
const POP := preload("res://sounds/seam_pop.wav")
const BOOM := preload("res://sounds/low_boom.wav")
const THUMP := preload("res://sounds/soft_thump.wav")
const STAGE_LABELS := [
	"Nothing: it just vanishes", "1 · A warning: it swells", "2 · A hold: hit-stop",
	"3 · The break: chunks fly", "4 · The impact: kick, boom, linger", "5 · A boss: colour drains, time crawls",
]

## Every kill takes one swing of the mallet.
## Beat one, a warning: the enemy swells for a few frames, so you see it coming.
const SWELL_SCALE := 1.36
const SWELL_SECONDS := 0.2
## Beat two, a hold: the whole game crawls for about a tenth of a second of real time.
const HIT_STOP_SECONDS := 0.14
const HIT_STOP_SCALE := 0.04
## Beat three, the break: pieces of the plush fly away from the blow and roll, with tufts of stuffing.
const CHUNK_SPEED := 1.8
const CHUNK_LIFT := 2.8
const CHUNK_SPIN := 8.0
const TUFTS := 26
const TUFT_SPEED := 2.2
## Without the next beat the pieces are gone a moment after they land.
const QUICK_CLEAR_SECONDS := 2.0
## Beat four, the impact: the camera jolts, a deep boom plays, and the pieces linger, then shrink away.
const CAMERA_KICK := 0.09
const BOOM_DB := 0.0
const LINGER_SECONDS := 1.8
const FADE_SECONDS := 0.6
## While they fade the pieces also shrink to this fraction of their size.
const FADE_SHRINK := 0.8
## The head piece rocks up on its rim so its X eyes face the camera, this long after the break.
const SETTLE_AFTER_SECONDS := 0.9
const SETTLE_SECONDS := 0.35
const SETTLE_TILT_DEGREES := 32.0
## The boss: the colour drains and time crawls for a couple of real seconds before its pieces fly.
const BOSS_SCALE := 1.5
const BOSS_SWELL_SCALE := 1.3
const BOSS_TIME_SCALE := 0.2
const BOSS_HOLD_SECONDS := 2.4
const BOSS_DRAIN_SECONDS := 0.5
const BOSS_RECOVER_SECONDS := 0.9
const BOSS_SATURATION := 0.0
## The enemies' nerves: they watch the hero and back away while the mallet winds up.
const FLINCH_SECONDS := 0.26
const BACK_AWAY_METRES := 0.16
## Where everyone stands. The queue recedes along the belt, one slot behind the next.
const HERO_AT := Vector3(-0.85, 0.0, -0.3)
const TARGET_AT := Vector3(0.8, 0.0, 0.3)
const QUEUE_STEP := Vector3(1.25, 0.0, -1.3)
## The camera backs away this far for the boss, so its giant swell stays in frame.
const BOSS_CAMERA_PULL := 1.3
## A boss breaks into bigger pieces, which fly a little less far.
const BOSS_CHUNK_SPEED_SCALE := 0.55
const BOSS_ALONE_AT := Vector3(1.15, 0.0, -0.7)
const HERO_BOSS_AT := Vector3(-1.05, 0.0, -0.5)
## The boss waits further back than the one slot, so it looms behind the line instead of crowding it.
const BOSS_QUEUE_GAP := 0.7
## How long the line takes to shuffle up once the front enemy is gone.
const SHUFFLE_SECONDS := 0.8
const SEED := 20261130

@export var stage: Stage = Stage.IMPACT
## Where the camera looks. Its position is the camera node's own.
@export var look_at_point := Vector3(0.3, 0.95, -0.3)

@onready var camera: Camera3D = $Camera3D
@onready var environment: Environment = $WorldEnvironment.environment
@onready var effects: Node3D = $Effects
@onready var guide: CanvasLayer = $Guide
@onready var stage_label: Label = $Guide/Stage

var hero: Plush
var mallet_face: Marker3D
var enemies: Array[Plush] = []
var boss: Plush
## The enemies standing on the belt, the first one in the mallet's way.
var queue: Array[Plush] = []
var target: Plush
var swing_time := -1.0
var landed := false
## Bumped on every reset, so a hit-stop or a timer that outlives a reset knows to stop.
var epoch := 0
var kick_tween: Tween
var colour_tween: Tween
var rng := RandomNumberGenerator.new()
var thumps := 0
var base_saturation := 1.0
var camera_pull := Vector3.ZERO


func _ready() -> void:
	camera.look_at(look_at_point)
	Looks.fluff()
	base_saturation = environment.adjustment_saturation
	hero = _spawn(PlushMotion.Mode.HERO, 0.0, 1.0)
	dress_hero()
	for look in Looks.ENEMIES:
		enemies.append(_spawn(PlushMotion.Mode.WARY, look.hue, look.saturation))
	boss = _spawn(PlushMotion.Mode.WARY, Looks.BOSS.hue, Looks.BOSS.saturation)
	reset_factory()


func _spawn(mode: PlushMotion.Mode, hue: float, saturation: float) -> Plush:
	var plush: Plush = PLUSH_SCENE.instantiate()
	plush.motion_mode = mode
	plush.hue_shift = hue
	plush.saturation = saturation
	add_child(plush)
	return plush


## Turn a plush about the vertical to face a direction. The model looks along +Z.
func face(plush: Node3D, direction: Vector3) -> void:
	plush.rotation.y = atan2(direction.x, direction.z)


## The mallet rides a BoneAttachment3D on the hero's right hand bone, so the arm bones the swing
## turns carry it. The hard hat sits on the head bone.
func dress_hero() -> void:
	var grip := BoneAttachment3D.new()
	grip.bone_name = &"DEF-hand.R"
	hero.skeleton.add_child(grip)
	var mallet := Props.make_mallet()
	grip.add_child(mallet)
	mallet_face = mallet.get_node("Head/Face")
	var head := BoneAttachment3D.new()
	head.bone_name = &"DEF-head"
	hero.skeleton.add_child(head)
	head.add_child(Props.make_hard_hat())


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: Key = event.physical_keycode
	if key >= KEY_0 and key <= KEY_5:
		stage = (key - KEY_0) as Stage
		reset_factory()
	elif key == KEY_R:
		reset_factory()
	elif key == KEY_H:
		guide.visible = not guide.visible
	elif key == KEY_SPACE:
		strike()


## Space: swing the mallet at the enemy at the front of the belt. Once it is gone, the next one
## shuffles up.
func strike() -> void:
	if swing_time >= 0.0:
		return
	if target == null or not target.visible:
		_next_in_line()
		return
	swing_time = 0.0
	landed = false


func _process(delta: float) -> void:
	_watch_the_hero()
	if swing_time < 0.0:
		return
	swing_time += delta
	hero.motion.swing_time = swing_time
	if not landed and swing_time >= PlushMotion.contact_time():
		landed = true
		resolve_hit()
	if swing_time >= PlushMotion.duration():
		swing_time = -1.0
		hero.motion.swing_time = -1.0


## Every enemy on the belt watches the hero. While the mallet winds up the front one throws its
## arms up and backs away, and the ones behind it flinch a little too.
func _watch_the_hero() -> void:
	var winding := swing_time >= 0.0 and not landed
	var progress := clampf(swing_time / FLINCH_SECONDS, 0.0, 1.0) if winding else 0.0
	for i in queue.size():
		var enemy := queue[i]
		if not enemy.visible:
			continue
		enemy.motion.threat = progress * (1.0 if i == 0 else 0.45)
		var away := (enemy.global_position - hero.global_position) * Vector3(1.0, 0.0, 1.0)
		var slot: Vector3 = enemy.get_meta(&"slot")
		enemy.position = slot + away.normalized() * BACK_AWAY_METRES * enemy.motion.threat_now


func resolve_hit() -> void:
	var enemy := target
	var mine := epoch
	var point := mallet_face.global_position
	var away := (enemy.global_position - hero.global_position) * Vector3(1.0, 0.0, 1.0)
	var push := away.normalized()
	play_at(BONK, point, -2.0)
	if stage >= Stage.WARNING:
		await swell(enemy)
		if mine != epoch:
			return
	if stage == Stage.BOSS:
		await boss_slow_motion(enemy)
	elif stage >= Stage.HOLD:
		await hit_stop(HIT_STOP_SECONDS)
	if mine != epoch:
		return
	if stage >= Stage.BREAK:
		break_apart(enemy, push, point)
	else:
		vanish(enemy)


## Beat one: the enemy swells for a few frames. Only its scale changes, never a collision shape.
func swell(enemy: Plush) -> void:
	var size: float = enemy.get_meta(&"size")
	var big := BOSS_SWELL_SCALE if stage == Stage.BOSS else SWELL_SCALE
	var tween := create_tween().set_parallel()
	tween.tween_property(enemy, "scale", Vector3.ONE * size * big, SWELL_SECONDS) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(enemy.motion, "swelling", 1.0, SWELL_SECONDS)
	await get_tree().create_timer(SWELL_SECONDS, false).timeout


## Beat two: the game crawls, and a timer that ignores the crawl says when it is over. The timer
## still stops with the tree, so pausing the game in the middle of a hit-stop holds it there.
func hit_stop(seconds: float) -> void:
	var mine := epoch
	Engine.time_scale = HIT_STOP_SCALE
	# process_always = false, process_in_physics = false, ignore_time_scale = true.
	await get_tree().create_timer(seconds, false, false, true).timeout
	if mine == epoch:
		Engine.time_scale = 1.0


## For a boss, beat two is longer: the world drains to grey and time crawls before the pieces fly.
func boss_slow_motion(enemy: Plush) -> void:
	var mine := epoch
	Engine.time_scale = BOSS_TIME_SCALE
	if colour_tween != null:
		colour_tween.kill()
	colour_tween = create_tween().set_ignore_time_scale(true)
	colour_tween.tween_property(environment, "adjustment_saturation", BOSS_SATURATION, BOSS_DRAIN_SECONDS)
	var size: float = enemy.get_meta(&"size")
	var tween := create_tween()
	tween.tween_property(enemy, "scale", Vector3.ONE * size * (BOSS_SWELL_SCALE + 0.12), BOSS_HOLD_SECONDS * BOSS_TIME_SCALE)
	await get_tree().create_timer(BOSS_HOLD_SECONDS, false, false, true).timeout
	if mine == epoch:
		Engine.time_scale = 1.0


## Beat three: the enemy is swapped for pieces of itself, each a RigidBody3D that starts where the
## plush's own bone had it, and every one is launched away from the blow with apply_impulse.
func break_apart(enemy: Plush, push: Vector3, point: Vector3) -> void:
	var size: float = enemy.get_meta(&"size")
	var swollen := enemy.scale
	var reach := BOSS_CHUNK_SPEED_SCALE if stage == Stage.BOSS else 1.0
	enemy.hide()
	queue.erase(enemy)
	enemy.motion.active = false
	enemy.tint.set_shader_parameter(&"dead", 1.0)
	enemy.tint.set_shader_parameter(&"blink", 0.0)
	var pieces: Array[RigidBody3D] = []
	for piece in Looks.make_pieces(PIECES, enemy, size, swollen):
		effects.add_child(piece)
		pieces.append(piece)
		var spread := rng.randf_range(0.6, 1.2)
		var away := (piece.global_position - point).normalized() * 0.5 + push + Vector3.UP * 0.45 + Vector3.BACK * 0.8
		launch(piece, away, CHUNK_SPEED * reach * spread)
		piece.apply_impulse(Vector3.UP * CHUNK_LIFT * piece.mass * rng.randf_range(0.7, 1.1))
		piece.apply_torque_impulse(Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * CHUNK_SPIN * piece.mass)
	for accessory in Looks.detach_accessories(enemy):
		effects.add_child(accessory)
		pieces.append(accessory)
		accessory.apply_impulse((push + Vector3.UP * 1.2) * CHUNK_SPEED * 0.4 * accessory.mass)
		accessory.apply_torque_impulse(Vector3(1.0, 2.0, 0.5) * CHUNK_SPIN * accessory.mass * 0.3)
	for tuft in Looks.make_tufts(TUFTS, point, size, rng):
		effects.add_child(tuft)
		tuft.apply_impulse((push * 0.6 + Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(0.3, 1.4), rng.randf_range(-1.0, 1.0))).normalized() * TUFT_SPEED * tuft.mass * rng.randf_range(0.6, 1.2))
		pieces.append(tuft)
	Looks.puff(effects, point, size)
	play_at(POP, point, -4.0)
	if stage >= Stage.IMPACT:
		kick_camera(push, 1.0)
		play_at(BOOM, point, BOOM_DB)
		linger_then_fade(pieces)
	else:
		quick_clear(pieces)
	if stage == Stage.BOSS:
		recover_colour()
	for piece in pieces:
		if piece.has_meta(&"thump") and stage >= Stage.BREAK:
			piece.body_entered.connect(_on_piece_landed.bind(piece), CONNECT_ONE_SHOT)
	settle_head(pieces)


## Launch a piece along a direction at a speed, whatever its mass.
func launch(piece: RigidBody3D, away: Vector3, speed: float) -> void:
	piece.apply_impulse(away.normalized() * speed * piece.mass)


## Beat four: the camera jolts away from the blow and comes back.
func kick_camera(swing: Vector3, boost: float) -> void:
	if kick_tween != null:
		kick_tween.kill()
	camera.h_offset = swing.dot(camera.global_basis.x) * CAMERA_KICK * boost
	camera.v_offset = swing.dot(camera.global_basis.y) * CAMERA_KICK * boost + CAMERA_KICK * 0.6 * boost
	kick_tween = create_tween().set_parallel()
	kick_tween.tween_property(camera, "h_offset", 0.0, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	kick_tween.tween_property(camera, "v_offset", 0.0, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Beat four: the pieces rest where they landed, then fade to nothing.
func linger_then_fade(pieces: Array[RigidBody3D]) -> void:
	var mine := epoch
	await get_tree().create_timer(LINGER_SECONDS, false).timeout
	if mine != epoch:
		return
	var tween := create_tween()
	tween.tween_method(func(gone: float) -> void:
		for piece in pieces:
			if is_instance_valid(piece):
				Looks.set_solid(piece.get_meta(&"fades", []), 1.0 - gone)
				piece.get_node("Visual").scale = Vector3.ONE * lerpf(1.0, FADE_SHRINK, gone) * piece.get_meta(&"size", 1.0), 0.0, 1.0, FADE_SECONDS)
	await tween.finished
	if mine != epoch:
		return
	for piece in pieces:
		if is_instance_valid(piece):
			piece.queue_free()


## Without the impact the pieces are simply gone.
func quick_clear(pieces: Array[RigidBody3D]) -> void:
	var mine := epoch
	await get_tree().create_timer(QUICK_CLEAR_SECONDS, false).timeout
	if mine != epoch:
		return
	for piece in pieces:
		if is_instance_valid(piece):
			piece.queue_free()


## The head piece rocks up on its rim so its X eyes look at the camera.
func settle_head(pieces: Array[RigidBody3D]) -> void:
	var mine := epoch
	await get_tree().create_timer(SETTLE_AFTER_SECONDS, false).timeout
	if mine != epoch:
		return
	for piece in pieces:
		if is_instance_valid(piece) and piece.has_meta(&"face"):
			Looks.rock_up(self, piece, camera.global_position, SETTLE_TILT_DEGREES, SETTLE_SECONDS)


func recover_colour() -> void:
	if colour_tween != null:
		colour_tween.kill()
	colour_tween = create_tween().set_ignore_time_scale(true)
	colour_tween.tween_interval(0.35)
	colour_tween.tween_property(environment, "adjustment_saturation", base_saturation, BOSS_RECOVER_SECONDS)


## No beats: the enemy is just gone.
func vanish(enemy: Plush) -> void:
	_clear_enemy(enemy)


func _clear_enemy(enemy: Plush) -> void:
	enemy.hide()
	queue.erase(enemy)


func _on_piece_landed(_body: Node, piece: RigidBody3D) -> void:
	if thumps < 3 and piece.linear_velocity.length() > 0.8:
		thumps += 1
		play_at(THUMP, piece.global_position, -9.0 - 2.0 * thumps)


## The next enemy shuffles up the belt to the front (a defeated one is gone).
func _next_in_line() -> void:
	if queue.is_empty():
		reset_factory()
		return
	for i in queue.size():
		var enemy := queue[i]
		var from: Vector3 = enemy.get_meta(&"slot")
		var to := TARGET_AT + QUEUE_STEP * (float(i) + (BOSS_QUEUE_GAP if enemy == boss else 0.0))
		create_tween().tween_method(func(at: Vector3) -> void: enemy.set_meta(&"slot", at), from, to, SHUFFLE_SECONDS) \
				.set_trans(Tween.TRANS_SINE)
	target = queue[0]
	_aim_everyone()


func reset_factory() -> void:
	epoch += 1
	Engine.time_scale = 1.0
	rng.seed = SEED
	thumps = 0
	for tween in [kick_tween, colour_tween]:
		if tween != null:
			tween.kill()
	environment.adjustment_saturation = base_saturation
	camera.h_offset = 0.0
	camera.v_offset = 0.0
	camera.position -= camera_pull
	camera_pull = camera.global_basis.z * BOSS_CAMERA_PULL if stage == Stage.BOSS else Vector3.ZERO
	camera.position += camera_pull
	swing_time = -1.0
	landed = false
	hero.motion.swing_time = -1.0
	for child in effects.get_children():
		child.queue_free()
	var alone := stage == Stage.BOSS
	# Who is on the belt: the enemy this stage takes down first, then the rest, the boss last.
	queue.clear()
	if not alone:
		for i in range(stage, enemies.size()):
			queue.append(enemies[i])
	queue.append(boss)
	for plush in enemies + [boss]:
		plush.hide()
	hero.position = HERO_BOSS_AT if alone else HERO_AT
	hero.stand()
	for i in queue.size():
		var enemy := queue[i]
		var big := enemy == boss
		var size := BOSS_SCALE if big else 1.0
		enemy.set_meta(&"size", size)
		var behind := float(i) + (BOSS_QUEUE_GAP if big and not alone else 0.0)
		var slot := BOSS_ALONE_AT if alone else TARGET_AT + QUEUE_STEP * behind
		enemy.set_meta(&"slot", slot)
		enemy.position = slot
		enemy.scale = Vector3.ONE * size
		enemy.stand()
		enemy.motion.watch_yaw = 0.0
		Looks.dress_enemy(enemy, Looks.BOSS if big else Looks.ENEMIES[enemies.find(enemy)])
		enemy.show()
	target = queue[0]
	_aim_everyone()
	stage_label.text = STAGE_LABELS[stage]


func _aim_everyone() -> void:
	face(hero, queue[0].get_meta(&"slot") - hero.position)
	for enemy in queue:
		# Half at the hero and half at the camera, so every face is in view.
		var slot: Vector3 = enemy.get_meta(&"slot")
		var to_hero := (hero.global_position - slot).normalized()
		var to_camera := (camera.global_position - slot) * Vector3(1.0, 0.0, 1.0)
		face(enemy, to_hero + to_camera.normalized())
		enemy.motion.watch_yaw = rad_to_deg(wrapf(atan2(to_hero.x, to_hero.z) - enemy.rotation.y, -PI, PI))


func play_at(stream: AudioStream, point: Vector3, volume_db := 0.0) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = volume_db
	effects.add_child(player)
	player.global_position = point
	player.finished.connect(player.queue_free)
	player.play()
	return player
