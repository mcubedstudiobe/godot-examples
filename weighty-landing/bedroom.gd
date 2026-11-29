extends Node3D
## A kid's bedroom at night, side-on along a desk lit by one warm lamp. A plush hops across toy
## blocks, a drum, a stack of books and a rubber duck. The four tricks that give its landings
## weight live in hopper.gd as constants; this script feeds the inputs, runs the camera, and
## answers each landing (dust, a camera dip, a sound, the prop's own reaction). Number keys pick
## how many tricks are on.

const STAGE_LABELS := ["No tricks", "1 Stretch", "2 Squash and spring", "3 The ground answers", "4 Second jump"]
const SOUND_NAMES := [&"jump", &"land_soft", &"clack_a", &"clack_b", &"clack_c", &"drum_boom", &"duck_squeak_a",
		&"duck_squeak_b", &"duck_squeak_c", &"air_puff", &"book_thump"]

## After a reset the plush waits this long, so everything settles first.
## Landings softer than this (a metre a second) make no sound, dust or dip.
const SETTLE_IMPACT := 1.0
const READY_TICKS := 45
## How far the camera dips on a landing, per metre per second of fall speed, and at most.
const DIP_PER_SPEED := 0.014
const DIP_MAX := 0.13
## The dip returns like a spring: how stiff it is and how much it is damped.
const DIP_STIFFNESS := 240.0
const DIP_DAMPING := 17.0
## How long the plush stays startled after a boom or a squeak.
const STARTLE_SECONDS := 0.8

@export var stage := 4

## Levers the capture driver pulls instead of the keyboard.
var virtual_right := false
var virtual_left := false
var virtual_jump := false
## Press Enter to replay the scripted run, the one the video shows.
var autoplay := false

var camera: Camera3D
var room: Room
var hopper: Hopper
var props := {}
var effects := Node3D.new()
var guide := CanvasLayer.new()
var title_label := Label.new()
var sounds := {}
var sound_players: Array[AudioStreamPlayer] = []
var rng := RandomNumberGenerator.new()
var tick := 0
var locked := 0
var prev_held := false
var holding := false
var start := &"desk"
var startle_left := 0.0
var autoplay_tick := 0
## The camera's rig: it looks at a point that follows the plush, from a fixed offset.
var cam_offset := Vector3(0.0, 4.2, 20.0)
var cam_look_y := 1.2
var cam_follow := 4.0
var cam_reach := 0.7
var rig_x := 0.0
var rig_y := 0.0
var dip := 0.0
var dip_velocity := 0.0
var support_height := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.seed = 20261128
	_make_actions()
	room = Room.new()
	room.build(self)
	camera = room.camera
	effects.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(effects)
	_build_props()
	hopper = Hopper.new()
	hopper.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(hopper)
	hopper.landed.connect(_on_landed)
	hopper.jumped.connect(_on_jumped)
	_load_sounds()
	add_child(guide)
	_build_guide()
	reset_run()


func _make_actions() -> void:
	var map := {
		&"move_left": [KEY_A, KEY_LEFT],
		&"move_right": [KEY_D, KEY_RIGHT],
		&"jump": [KEY_SPACE, KEY_W, KEY_UP, KEY_Z],
	}
	for action: StringName in map:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key: Key in map[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)


func _build_props() -> void:
	var desk := Props.make_desk()
	room.add_child(desk)
	props[&"desk"] = desk
	for spec: Dictionary in Course.PROPS:
		var prop := Props.make(spec)
		room.add_child(prop)
		props[spec["name"]] = prop
	Course.build_colliders(room, props)
	room.add_scene_dressing()


func _load_sounds() -> void:
	for sound_name: StringName in SOUND_NAMES:
		var path := "res://sounds/%s.wav" % sound_name
		if ResourceLoader.exists(path):
			sounds[sound_name] = load(path)
	for i in 8:
		var player := AudioStreamPlayer.new()
		# A sound that has started plays out even while the game is held.
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(player)
		sound_players.append(player)


func _play(sound_name: StringName, volume_db := 0.0, pitch := 1.0) -> void:
	if not sounds.has(sound_name):
		return
	for player in sound_players:
		if not player.playing:
			player.stream = sounds[sound_name]
			player.volume_db = volume_db
			player.pitch_scale = pitch
			player.play()
			return


func _build_guide() -> void:
	for label: Label in [title_label]:
		label.add_theme_font_size_override(&"font_size", 26)
		label.add_theme_constant_override(&"outline_size", 8)
		label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.8))
		guide.add_child(label)
	title_label.position = Vector2(24, 18)
	var keys := Label.new()
	keys.text = "A/D or arrows  run     Space  jump (again in the air)     0-4  how many tricks     C  collision shape\nEnter  replay the scripted run     N  next start     R  reset     P  pause     H  hide this guide"
	keys.add_theme_font_size_override(&"font_size", 18)
	keys.add_theme_constant_override(&"outline_size", 8)
	keys.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.8))
	keys.anchor_top = 1.0
	keys.anchor_bottom = 1.0
	keys.offset_left = 24.0
	keys.offset_top = -66.0
	guide.add_child(keys)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: Key = event.physical_keycode
	if key >= KEY_0 and key <= KEY_4:
		stage = key - KEY_0
		reset_run()
	elif key == KEY_R:
		reset_run()
	elif key == KEY_N:
		var names: Array = Course.STARTS.keys()
		start = names[(names.find(start) + 1) % names.size()]
		reset_run()
	elif key == KEY_C:
		hopper.show_collision(not hopper.collision_view.visible)
	elif key == KEY_H:
		guide.visible = not guide.visible
	elif key == KEY_P:
		hold(not holding)
	elif key == KEY_ENTER:
		start = &"desk"
		reset_run()
		autoplay = true


## Back to the start spot with the chosen tricks on, everything settled.
func reset_run() -> void:
	hopper.layers = Hopper.Layers.for_stage(stage)
	hopper.respawn(Course.STARTS[start])
	for prop: Prop in props.values():
		prop.reset()
	tick = 0
	autoplay_tick = 0
	locked = READY_TICKS
	prev_held = false
	autoplay = false
	startle_left = 0.0
	dip = 0.0
	dip_velocity = 0.0
	support_height = Course.STARTS[start].y
	rig_x = hopper.position.x
	rig_y = support_height * 0.5
	_place_camera()
	title_label.text = STAGE_LABELS[stage]


## Pause the game while the plush keeps breathing, blinking and moving its clips.
func hold(on: bool) -> void:
	holding = on
	get_tree().paused = on
	hopper.plush.keep_alive(on)


## The input for this tick: the keyboard, the capture driver's levers or the scripted run.
func _read_input() -> InputFrame:
	var frame := InputFrame.new()
	var held := Input.is_action_pressed(&"jump") or virtual_jump
	var move := Input.get_axis(&"move_left", &"move_right")
	if virtual_right:
		move += 1.0
	if virtual_left:
		move -= 1.0
	if autoplay:
		var scripted := _scripted(autoplay_tick)
		autoplay_tick += 1
		move = scripted.x
		held = scripted.y > 0.5
	frame.move = clampf(move, -1.0, 1.0)
	frame.jump_held = held
	frame.jump_pressed = held and not prev_held
	frame.jump_released = prev_held and not held
	prev_held = held
	return frame


## The scripted run as (move, jump held) at a tick.
func _scripted(at: int) -> Vector2:
	var moving := 0.0
	var held := 0.0
	for event: Array in Course.RUN:
		if event[0] > at:
			break
		match event[1]:
			"right": moving = 1.0
			"stop": moving = 0.0
			"press": held = 1.0
			"release": held = 0.0
	return Vector2(moving, held)


func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	var frame: InputFrame
	if locked > 0:
		locked -= 1
		frame = InputFrame.new()
	else:
		frame = _read_input()
		tick += 1
	hopper.physics_step(frame, delta)
	if hopper.is_on_floor():
		support_height = hopper.position.y
		_follow_surface()
	if startle_left > 0.0:
		startle_left -= delta
		if startle_left <= 0.0:
			hopper.plush.set_pose(PlushMotion.Pose.LIVE)
	if hopper.position.y < -6.0:
		reset_run()


## The plush stands on whatever it landed on; a drum skin or a duck's back gives under it.
func _follow_surface() -> void:
	var prop: Prop = hopper.support.get_meta(&"prop") if hopper.support != null and hopper.support.has_meta(&"prop") else null
	hopper.set_sink(prop.surface_drop() if prop != null else 0.0)


func _on_jumped(in_air: bool) -> void:
	if in_air:
		_play(&"air_puff", -2.0, 1.0)
		Effects.air_burst(effects, hopper.global_position + Vector3(0.0, 0.1, 0.1))
	else:
		_play(&"jump", -6.0, rng.randf_range(0.97, 1.04))


func _on_landed(support: Object, impact: float) -> void:
	if impact < SETTLE_IMPACT:
		return # Settling onto the desk at the start of a run is not a landing.
	var prop: Prop = support.get_meta(&"prop") if support != null and support.has_meta(&"prop") else null
	var hard := clampf(impact / 8.0, 0.3, 1.2)
	if hopper.layers.squash:
		_play(&"land_soft", linear_to_db(hard) - 4.0, rng.randf_range(0.94, 1.06))
	if not hopper.layers.ground:
		return
	Effects.dust(effects, hopper.global_position + Vector3(0.0, 0.05, 0.2), clampf(impact * Hopper.DUST_PER_SPEED, 0.3, 1.0))
	dip = -minf(impact * DIP_PER_SPEED, DIP_MAX)
	dip_velocity = 0.0
	if prop == null:
		return
	prop.react(impact)
	match prop.kind:
		&"block":
			_play([&"clack_a", &"clack_b", &"clack_c"][rng.randi() % 3], linear_to_db(hard) - 1.0, rng.randf_range(0.95, 1.05))
		&"drum":
			_play(&"drum_boom", linear_to_db(hard) - 2.0, 1.0)
			_startle()
		&"books":
			_play(&"book_thump", linear_to_db(hard) - 2.0, rng.randf_range(0.95, 1.05))
		&"duck":
			_play([&"duck_squeak_a", &"duck_squeak_b", &"duck_squeak_c"][rng.randi() % 3], linear_to_db(hard) - 1.0, rng.randf_range(0.97, 1.03))
			_startle()


func _startle() -> void:
	hopper.plush.set_pose(PlushMotion.Pose.STARTLED)
	startle_left = STARTLE_SECONDS


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	var lead := signf(hopper.velocity.x) * cam_reach if absf(hopper.velocity.x) > 0.5 else 0.0
	var k := 1.0 - exp(-delta * cam_follow)
	rig_x = lerpf(rig_x, hopper.position.x + lead, k)
	rig_y = lerpf(rig_y, support_height * 0.5, 1.0 - exp(-delta * 2.0))
	dip_velocity += (-DIP_STIFFNESS * dip - DIP_DAMPING * dip_velocity) * delta
	dip += dip_velocity * delta
	_place_camera()
	for prop: Prop in props.values():
		prop.animate(delta)


func _place_camera() -> void:
	var look := Vector3(rig_x, cam_look_y + rig_y + dip, 0.0)
	camera.position = look + cam_offset
	camera.look_at(look, Vector3.UP)
