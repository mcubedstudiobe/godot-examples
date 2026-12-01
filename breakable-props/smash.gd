class_name Smash
extends Node3D
## The smash room. A plush in safety goggles walks a row of crates and clay pots and hits each one with a bat.
## Press 0 for the plain hit, where the prop simply vanishes, then 1 to 4 to add each stage on top of the one
## before. Every knob is a named constant here, and the randomness is seeded, so a run is the same every time.
##
##   stage 1  the prop turns bright and pinches inward for a frame or two
##   stage 2  the prop is swapped for its pre-cut copy, every piece a RigidBody3D pushed away from the hit
##   stage 3  noise: the break crunches, and each piece knocks on the floor
##   stage 4  clean-up: the debris stays a few seconds, then shrinks to nothing

enum Stage { PLAIN, FLASH, SWAP, NOISE, CLEAN_UP }

signal hit(prop: Prop, point: Vector3)
signal swapped(prop: Prop, pieces: Array[RigidBody3D])
signal knocked(piece: RigidBody3D, speed: float)
signal shrink_started(prop: Prop)
signal cleared(prop: Prop)

const PLUSH_SCENE := preload("res://plush.tscn")
const WOOD_BREAK := preload("res://sounds/crate_break.wav")
const CLAY_BREAK := preload("res://sounds/pot_break.wav")
const KNOCK := preload("res://sounds/knock.wav")
const WHOOSH := preload("res://sounds/whoosh.wav")
const KEY_STAGES := {KEY_0: 0, KEY_1: 1, KEY_2: 2, KEY_3: 3, KEY_4: 4}
const STAGE_NAMES := [
	"a plain hit: the prop just vanishes", "stage 1: it flashes bright and pinches",
	"stage 2: it is swapped for rigid-body pieces", "stage 3: the break crunches and each piece knocks",
	"stage 4: the debris shrinks away",
]
const SEED := 20261130
## The row: two crates, then a pot, a crate and a pot again. The plush stands this far before each prop along the row and this
## far in front of it, facing along the row.
const KINDS := [Breakables.Kind.CRATE, Breakables.Kind.CRATE, Breakables.Kind.POT, Breakables.Kind.CRATE,
		Breakables.Kind.POT, Breakables.Kind.CRATE]
const HERO_BEHIND := 0.78
const HERO_FRONT := 0.16
const HERO_YAW_DEGREES := 50.0
## The plush runs to the next prop in this many seconds, and the head turns this far toward the camera.
const STEP_SECONDS := 0.62
const HEAD_YAW_DEGREES := 38.0
## Stage one: the prop turns bright and pinches inward for this many frames of game time.
const FLASH_FRAMES := 2
const PINCH_SCALE := Vector3(0.78, 0.86, 0.78)
## Stage two: each piece is pushed away from the hit at this speed, from this far off its centre so it spins.
const BURST_SPEED := 2.3
const SPIN_OFFSET := 0.07
## Stage three: the break and each piece's knock. A knock plays on a piece's first floor contact, at most
## this many for one break and this far apart, with a small seeded random pitch.
const BREAK_VOLUME_DB := -4.0
const KNOCK_VOLUME_DB := -12.0
const KNOCK_MIN_SPEED := 0.7
const KNOCK_GAP_SECONDS := 0.07
const MAX_KNOCKS := 6
const CRATE_KNOCK_PITCH := Vector2(0.88, 1.08)
const POT_KNOCK_PITCH := Vector2(1.15, 1.45)
const WHOOSH_VOLUME_DB := -14.0
## Stage four: the debris waits this long, then shrinks to nothing in this long.
const DEBRIS_SECONDS := 3.0
const SHRINK_SECONDS := 0.7
## The collision layers: the room is 1, the pieces are 2.
const WORLD_LAYER := 1
const PIECE_LAYER := 2

@export var stage: Stage = Stage.CLEAN_UP

var scenery := Scenery.new()
var hero: Plush
var camera := Camera3D.new()
var effects := Node3D.new()
var props: Array[Prop] = []
var rng := RandomNumberGenerator.new()
var guide := Label.new()
## Which prop is next, and where the swing is. Frames of game time count down the flash.
var current := 0
var swing_time := -1.0
var landed := false
var whooshed := false
var flash_left := -1
var flashing: Prop
var hit_point := Vector3.ZERO
var moving := -1.0
var from_x := 0.0
## Each broken prop's debris: its pieces, its age and how many knocks it has made.
var debris: Array[Dictionary] = []
var ticks := 0
var epoch := 0
var camera_target := Vector3.ZERO
var cam_offset := Vector3(0.7, 1.7, 5.6)
var look_offset := Vector3(0.7, 0.95, 0.0)


func _ready() -> void:
	add_child(scenery)
	scenery.build()
	add_child(effects)
	hero = PLUSH_SCENE.instantiate()
	add_child(hero)
	add_child(camera)
	camera.fov = 34.0
	camera.current = true
	_add_guide()
	if get_viewport().get_visible_rect().size.aspect() < 1.0:
		camera.keep_aspect = Camera3D.KEEP_WIDTH
		camera.fov = 44.0
		cam_offset = Vector3(0.4, 0.9, 3.0)
		look_offset = Vector3(0.4, 0.22, 0.0)
	reset()


## Start the row again at this run's stage.
func reset() -> void:
	epoch += 1
	rng.seed = SEED
	ticks = 0
	for child in effects.get_children():
		effects.remove_child(child)
		child.queue_free()
	for prop in props:
		remove_child(prop)
		prop.queue_free()
	props.clear()
	debris.clear()
	for i in KINDS.size():
		var prop := Prop.new(KINDS[i], float(i) * 1.7)
		prop.name = "%s%d" % ["Crate" if KINDS[i] == Breakables.Kind.CRATE else "Pot", i]
		prop.position = Vector3(Scenery.slot_x(i), 0.0, 0.0)
		prop.rotation.y = [0.0, 0.0, 0.12, -0.1, 0.0, 0.08][i]
		add_child(prop)
		props.append(prop)
	current = 0
	swing_time = -1.0
	landed = false
	whooshed = false
	flash_left = -1
	flashing = null
	moving = -1.0
	hero.motion.reset()
	hero.stand()
	hero.position = Vector3(_stand_x(0), 0.0, HERO_FRONT)
	hero.rotation.y = deg_to_rad(HERO_YAW_DEGREES)
	hero.motion.look_yaw = HEAD_YAW_DEGREES
	_follow_camera(1.0)
	guide.text = "Space: swing    0 to 4: add a stage    R: reset    H: hide this\nstage %d  ·  %s" % [stage, STAGE_NAMES[stage]]


func _stand_x(index: int) -> float:
	return Scenery.slot_x(index) - HERO_BEHIND


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if KEY_STAGES.has(key.keycode):
		stage = KEY_STAGES[key.keycode]
		reset()
	elif key.keycode == KEY_R:
		reset()
	elif key.keycode == KEY_H:
		guide.visible = not guide.visible
	elif key.keycode == KEY_SPACE:
		swing()


## Space: swing the bat at the next prop. Once the row is used up, Space sets it out again.
func swing() -> void:
	if swing_time >= 0.0 or moving >= 0.0 or flash_left >= 0:
		return
	if current >= props.size():
		reset()
		return
	swing_time = 0.0
	landed = false
	whooshed = false


func _physics_process(delta: float) -> void:
	ticks += 1
	_step_flash()
	_step_swing(delta)
	_step_walk(delta)
	_step_debris(delta)
	_step_look(delta)
	_follow_camera(1.0 - exp(-7.0 * delta))


func _step_swing(delta: float) -> void:
	if swing_time < 0.0:
		return
	swing_time += delta
	hero.motion.swing_time = swing_time
	if not whooshed and swing_time >= PlushMotion.contact_time() - 0.16:
		whooshed = true
		_play(WHOOSH, hero.global_position + Vector3(0.0, 0.8, 0.0), WHOOSH_VOLUME_DB, 1.0)
	if not landed and swing_time >= PlushMotion.contact_time():
		landed = true
		_hit(props[current])
	if swing_time >= PlushMotion.duration():
		swing_time = -1.0
		hero.motion.swing_time = -1.0


## The bat has reached the prop. The hit point is where the bat's face meets the prop's own box.
func _hit(prop: Prop) -> void:
	var face := hero.bat.get_node("Face") as Marker3D
	var box := Vector3(Breakables.CRATE_EDGE * 0.5, Breakables.CRATE_EDGE * 0.5, Breakables.CRATE_EDGE * 0.5)
	var local := prop.to_local(face.global_position) - Vector3(0.0, box.y, 0.0)
	hit_point = prop.to_global(local.clamp(-box, box) + Vector3(0.0, box.y, 0.0))
	hit.emit(prop, hit_point)
	if stage >= Stage.NOISE:
		# The crack belongs to the moment of contact, so it starts with the flash, not two frames later.
		_play(WOOD_BREAK if prop.kind == Breakables.Kind.CRATE else CLAY_BREAK, hit_point, BREAK_VOLUME_DB, 1.0)
	if stage >= Stage.FLASH:
		# Stage one: the whole prop turns bright and pinches inward, for FLASH_FRAMES frames.
		prop.set_flash(1.0)
		prop.whole.scale = PINCH_SCALE
		flash_left = FLASH_FRAMES
		flashing = prop
	else:
		_vanish(prop)


func _step_flash() -> void:
	if flash_left < 0:
		return
	flash_left -= 1
	if flash_left > 0:
		return
	flash_left = -1
	var prop := flashing
	flashing = null
	prop.set_flash(0.0)
	prop.whole.scale = Vector3.ONE
	if stage >= Stage.SWAP:
		_swap(prop, hit_point)
	else:
		_vanish(prop)


## Without the swap the prop is simply gone.
func _vanish(prop: Prop) -> void:
	prop.whole.visible = false
	prop.collider.collision_layer = 0
	cleared.emit(prop)


## Stage two: hide the whole prop, show the pre-cut copy, and push every piece away from the hit point.
func _swap(prop: Prop, point: Vector3) -> void:
	prop.whole.hide()
	prop.collider.collision_layer = 0
	prop.precut.show()
	prop.precut.reparent(effects, true)
	var group := {"prop": prop, "pieces": prop.pieces, "age": 0.0, "knocks": 0, "last_knock": -1.0, "clearing": false}
	debris.append(group)
	for piece in prop.pieces:
		piece.freeze = false
		piece.collision_layer = PIECE_LAYER
		piece.collision_mask = WORLD_LAYER | PIECE_LAYER
		var away := (piece.global_position - point).normalized()
		var offset := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * SPIN_OFFSET
		piece.apply_impulse(away * BURST_SPEED * piece.mass, offset)
	swapped.emit(prop, prop.pieces)
	if stage >= Stage.NOISE:
		_make_noise(group)


## Stage three: each piece knocks on its first floor contact (the crack itself plays at the hit).
func _make_noise(group: Dictionary) -> void:
	for piece: RigidBody3D in group["pieces"]:
		piece.contact_monitor = true
		piece.max_contacts_reported = 4
		piece.body_entered.connect(_on_piece_touched.bind(piece, group))


func _on_piece_touched(body: Node, piece: RigidBody3D, group: Dictionary) -> void:
	if not body.is_in_group(&"floor") or piece.has_meta(&"knocked"):
		return
	piece.set_meta(&"knocked", true)
	var speed := piece.linear_velocity.length()
	var now := float(ticks) / Engine.physics_ticks_per_second
	if speed < KNOCK_MIN_SPEED or group["knocks"] >= MAX_KNOCKS or now - group["last_knock"] < KNOCK_GAP_SECONDS:
		return
	group["knocks"] += 1
	group["last_knock"] = now
	var pitch_range := CRATE_KNOCK_PITCH if (group["prop"] as Prop).kind == Breakables.Kind.CRATE else POT_KNOCK_PITCH
	_play(KNOCK, piece.global_position, KNOCK_VOLUME_DB, rng.randf_range(pitch_range.x, pitch_range.y))
	knocked.emit(piece, speed)


func _step_debris(delta: float) -> void:
	for group in debris.duplicate():
		if group["clearing"]:
			continue
		group["age"] += delta
		if group["age"] >= DEBRIS_SECONDS:
			group["clearing"] = true
			_clear(group)


## Without stage four the debris is gone in one frame. With it, every piece is frozen where it lies and its mesh
## shrinks to nothing, then the pieces are freed.
func _clear(group: Dictionary) -> void:
	var prop: Prop = group["prop"]
	var root := prop.precut
	if stage < Stage.CLEAN_UP:
		root.queue_free()
		debris.erase(group)
		cleared.emit(prop)
		return
	shrink_started.emit(prop)
	var mine := epoch
	var tween := create_tween().set_parallel()
	for piece: RigidBody3D in group["pieces"]:
		piece.freeze = true
		piece.collision_layer = 0
		tween.tween_property(piece.get_node("Visual"), "scale", Vector3.ZERO, SHRINK_SECONDS) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.finished.connect(func() -> void:
		if mine == epoch:
			root.queue_free()
			debris.erase(group)
			cleared.emit(prop))


## When the swing ends the plush runs to the next prop.
func _step_walk(delta: float) -> void:
	if moving < 0.0:
		if swing_time < 0.0 and landed and flash_left < 0 and moving < 0.0:
			landed = false
			current += 1
			if current < props.size():
				moving = 0.0
				from_x = hero.position.x
				hero.run_at(2.2)
		return
	moving += delta
	var k := clampf(moving / STEP_SECONDS, 0.0, 1.0)
	var e := ease(k, -1.6)
	hero.position.x = lerpf(from_x, _stand_x(current), e)
	var along := smoothstep(0.0, 0.2, k) * (1.0 - smoothstep(0.55, 1.0, k))
	hero.rotation.y = deg_to_rad(lerpf(HERO_YAW_DEGREES, 90.0, along))
	if k >= 1.0:
		moving = -1.0
		hero.stand()


## Between swings the plush eyes the next prop greedily: eyes wide, a lean toward it and an eager shimmy.
func _step_look(delta: float) -> void:
	var motion := hero.motion
	var hungry := swing_time < 0.0 and moving < 0.0 and current < props.size() and flash_left < 0
	var want := 1.0 if (hungry and current > 0) else 0.0
	motion.eager = move_toward(motion.eager, want, delta * 4.0)
	motion.wide = 0.5 * motion.eager
	motion.lean = 7.0 * motion.eager
	motion.look_yaw = HEAD_YAW_DEGREES - 6.0 * motion.eager
	motion.pitch = 4.0 * motion.eager


func _follow_camera(k: float) -> void:
	var focus := Vector3(hero.position.x, 0.0, 0.0)
	camera_target = camera_target.lerp(focus, k)
	camera.global_position = camera_target + cam_offset
	camera.look_at(camera_target + look_offset, Vector3.UP)


func _play(stream: AudioStream, point: Vector3, volume_db: float, pitch: float) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	effects.add_child(player)
	player.global_position = point
	player.finished.connect(player.queue_free)
	player.play()


func _add_guide() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	guide.position = Vector2(20.0, 14.0)
	guide.add_theme_font_size_override(&"font_size", 17)
	guide.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	guide.add_theme_constant_override(&"outline_size", 6)
	layer.add_child(guide)
