class_name Temple
extends Node3D
## The jungle-temple court: a plush explorer jogs on the spot while a stone totem spits
## suction-cup darts at its forehead. Press 0 for the plain roll, then 1 to 4 to add each step on top of
## the one before. Space rolls. R runs again.

const KEY_STAGES := {KEY_0: 0, KEY_1: 1, KEY_2: 2, KEY_3: 3, KEY_4: 4}
const STAGE_NAMES := ["a plain roll: it moves you, and the dart still lands", "i-frames: the hurtbox switches off",
		"show it: translucent, with fading copies", "speed: the roll's speed from a Curve", "dust and a swish that follows the speed"]
const SEED := 20261130
## Where the plush stands before a roll, on the floor.
const HOME_X := -0.35
## How quickly the camera catches up with the plush, per second.
const FOLLOW_RATE := 9.0
## The darts are drawn larger than a toy so they read at a distance.
const DART_SCALE := 1.15
## When each head spits, in seconds on the run's clock.
const DART_TIMES := [1.0, 4.4, 7.8, 11.2, 14.6]
## How long a dart takes to arrive, in seconds. A running plush is where the dart is aimed when it lands.
const FLIGHT := 0.5
## How the plush behaves around a dart: the turn toward the lens, and how soon it notices the dart.
const LOOK_YAW := 62.0
const NOTICE_SECONDS := 0.55
## The pull: how long the plush takes to reach the dart and to pull it off, in seconds.
const REACH_SECONDS := 0.22
const PULL_AT := 0.46
const ANNOYED_SECONDS := 1.3
const SMUG_SECONDS := 1.7
## How far the head turns toward the dart on the wall, past its usual turn toward the camera, in degrees.
const SMUG_TURN := 35.0
## Where the hand takes hold of the dart: how far up the shaft from the cup, in metres.
const GRIP_ALONG_SHAFT := 0.3
## Which arm pulls the dart, and how far the head bows to meet the hand, in degrees.
const PULL_ARM := &"L"
const PULL_BOW_DEGREES := 0.0

var stage := 0
var camera := Camera3D.new()
var scenery := Scenery.new()
var roller := Roller.new()
var puffs := Puffs.new()
var rng := RandomNumberGenerator.new()
var darts: Array[Dart] = []
var fill := OmniLight3D.new()
var guide := Label.new()
var run_clock := 0.0
var next_dart := 0
## Where the camera sits and what it looks at, relative to the plush's position on the floor.
var cam_offset := Vector3(0.93, 1.25, 4.6)
var look_offset := Vector3(0.93, 0.74, 0.0)
var cam_position := Vector3.ZERO
var cam_look := Vector3.ZERO
## The plush's reactions: when it was hit, and the dart it is reaching for.
var hit_clock := -1.0
var stuck: Dart
var smug_clock := -1.0
var noticing := 0.0


func _ready() -> void:
	seed(SEED)
	add_child(scenery)
	scenery.build()
	add_child(puffs)
	add_child(roller)
	roller.puffs = puffs
	add_child(fill)
	fill.light_color = Color(1.0, 0.86, 0.62)
	fill.light_energy = 0.9
	fill.omni_range = 5.0
	add_child(camera)
	camera.fov = 30.0
	camera.current = true
	_add_guide()
	if get_viewport().get_visible_rect().size.aspect() < 1.0:
		camera.keep_aspect = Camera3D.KEEP_WIDTH
		camera.fov = 42.0
		cam_offset = Vector3(0.83, 1.6, 5.0)
		look_offset = Vector3(0.83, 0.9, 0.0)
	set_stage(0, HOME_X)


## Start a run at a stage (0 plain, 1 to 4 the steps), with the plush at `x` on the floor.
func set_stage(new_stage: int, x: float) -> void:
	stage = new_stage
	for dart in darts:
		dart.queue_free()
	darts.clear()
	puffs.clear()
	rng.seed = SEED
	run_clock = 0.0
	next_dart = 0
	hit_clock = -1.0
	stuck = null
	smug_clock = -1.0
	noticing = 0.0
	roller.start(stage, x)
	guide.text = "Space: roll    0 to 4: add a step    R: run again\nstage %d  ·  %s" % [stage, STAGE_NAMES[stage]]
	_snap_camera()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if KEY_STAGES.has(key.keycode):
		set_stage(KEY_STAGES[key.keycode], HOME_X)
	elif key.keycode == KEY_R:
		set_stage(stage, HOME_X)


func _physics_process(delta: float) -> void:
	run_clock += delta
	roller.step(delta)
	_fire(delta)
	for dart in darts:
		dart.step(delta)
	for head in scenery.shooters:
		head.step(delta)
	puffs.step(delta)
	_react(delta)
	fill.global_position = roller.global_position + Vector3(0.6, 1.9, 1.5)
	_follow_camera(delta, false)


## The totem spits when the run's clock reaches the next time, at where the plush's forehead is right now.
func _fire(_delta: float) -> void:
	if next_dart >= DART_TIMES.size() or run_clock < DART_TIMES[next_dart]:
		return
	next_dart += 1
	var aim := roller.head_position()
	var head: StoneHead = scenery.shooters[0]
	var dart := Dart.new()
	dart.rng = rng
	dart.scale = Vector3.ONE * DART_SCALE
	add_child(dart)
	dart.launch(head.muzzle(), Vector3(aim.x, head.muzzle().y, aim.z), FLIGHT)
	dart.hit_plush.connect(_on_hit)
	darts.append(dart)
	head.spit()
	puffs.burst(head.muzzle(), 8, rng, Color(0.95, 0.92, 0.82), 0.2, Vector3(-1.0, 0.35, 0.6))


func _on_hit(dart: Dart) -> void:
	hit_clock = 0.0
	stuck = dart
	smug_clock = -1.0


## The plush notices a dart in the air, flinches when one lands, reaches up and pulls it off, annoyed,
## and looks back, smug, when one flies straight through it.
func _react(delta: float) -> void:
	var m := roller.plush.motion
	var incoming := false
	for dart in darts:
		if dart.state == Dart.State.FLYING:
			var gap := dart.global_position.distance_to(roller.head_position())
			if gap < Roller.RUN_SPEED * NOTICE_SECONDS + dart.velocity.length() * NOTICE_SECONDS:
				incoming = true
			var along := dart.global_position - roller.global_position
			if Vector2(along.x, along.z).length() < Roller.HURT_RADIUS * 0.7 and not roller.is_vulnerable():
				dart.passed_through = true
		elif dart.state == Dart.State.ON_WALL and dart.passed_through and smug_clock < 0.0 and not dart.celebrated:
			dart.celebrated = true
			smug_clock = 0.0
	noticing = move_toward(noticing, 1.0 if incoming else 0.0, delta * 6.0)
	var yaw := LOOK_YAW + 14.0 * noticing
	var wide := 0.55 * noticing
	var lid := 0.0
	var pitch := 0.0
	var tilt := 0.0
	var flinch := 0.0
	var reach := 0.0
	if hit_clock >= 0.0:
		# The reaction waits for the roll to end: the plush is spinning until then.
		if not roller.rolling:
			hit_clock += delta
		flinch = clampf(1.0 - hit_clock / 0.35, 0.0, 1.0)
		wide = lerpf(1.0, 0.0, clampf(hit_clock / 0.2, 0.0, 1.0))
		lid = 0.52 * smoothstep(0.1, 0.25, hit_clock) * (1.0 - smoothstep(ANNOYED_SECONDS - 0.4, ANNOYED_SECONDS, hit_clock))
		reach = smoothstep(0.12, 0.12 + REACH_SECONDS, hit_clock)
		if stuck != null and hit_clock >= PULL_AT:
			stuck.come_off(Vector3(1.9, 1.5, 0.5))
			stuck = null
		if stuck == null:
			reach = 1.0 - smoothstep(PULL_AT, PULL_AT + 0.25, hit_clock)
		if hit_clock >= ANNOYED_SECONDS:
			hit_clock = -1.0
	if smug_clock >= 0.0:
		smug_clock += delta
		var k := smoothstep(0.0, 0.25, smug_clock) * (1.0 - smoothstep(SMUG_SECONDS - 0.35, SMUG_SECONDS, smug_clock))
		yaw = lerpf(yaw, LOOK_YAW + SMUG_TURN, k)
		lid = maxf(lid, 0.46 * k)
		tilt = 7.0 * k
		pitch = -7.0 * k + 2.0 * sin(smug_clock * 5.0) * k
		wide = 0.0
		if smug_clock >= SMUG_SECONDS:
			smug_clock = -1.0
	if roller.rolling:
		yaw = 0.0
		wide = 0.0
	m.look_yaw = yaw
	m.wide = wide
	m.lid = lid
	m.pitch = pitch
	m.tilt = tilt
	m.flinch = flinch
	m.reach_amount = reach
	m.reach_side = PULL_ARM
	m.pitch += PULL_BOW_DEGREES * reach
	if stuck != null:
		m.reach_target = stuck.global_position + stuck.global_basis.z * GRIP_ALONG_SHAFT
	elif hit_clock >= 0.0:
		m.reach_target = roller.plush.head_attach.global_transform * Vector3(0.38, 0.45, 0.2)


func _snap_camera() -> void:
	_follow_camera(1.0 / 60.0, true)


## The camera frames the plush and the totem, and stays put.
func _follow_camera(delta: float, snap: bool) -> void:
	# The camera does not follow the roll: the plush rolls across a fixed frame, so the totem and the slab stay in view.
	var focus := Vector3(roller.home_x, 0.0, 0.0)
	var k := 1.0 if snap else 1.0 - exp(-FOLLOW_RATE * delta)
	cam_position = cam_position.lerp(focus + cam_offset, k)
	cam_look = cam_look.lerp(focus + look_offset, k)
	camera.global_position = cam_position
	camera.look_at(cam_look, Vector3.UP)


func _add_guide() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	guide.position = Vector2(20.0, 14.0)
	guide.add_theme_font_size_override(&"font_size", 17)
	guide.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	guide.add_theme_constant_override(&"outline_size", 6)
	layer.add_child(guide)
