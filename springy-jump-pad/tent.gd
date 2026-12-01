class_name Tent
extends Node3D
## The inside of a small circus tent, side-on. A plush ringmaster runs off a low ledge, lands on a drum-skin jump pad and is
## launched to a high ledge. The lesson is in jump_pad.gd; this script sets the scene up, reads the keys that pick a stage,
## runs the camera, and answers the pad's launch with the finishing touches (dust, a ripple, sounds).

const SOUND_NAMES := [&"twang", &"thump", &"puff", &"land"]
## Where the pad stands. The plush runs off the low ledge and falls onto the middle of it.
const PAD_X := -0.8
const START_AT := Vector3(-4.1, Circus.LOW_LEDGE_TOP, 0.0)
const STAGE_LABELS := ["Plain pad", "1 Load the spring", "2 Fire it", "3 Shape the player", "4 One launch velocity", "5 Dust, ripple, twang"]
## The scripted run (Enter): [tick, action, pressed]. The same run every time.
const AUTOPLAY := [[30, &"move_right", true], [100, &"move_right", false]]

@export var stage := 5

var circus: Circus
var camera: Camera3D
var jumper: Jumper
var pad: JumpPad
var drum: Drum
var trail: Trail
var effects := Node3D.new()
var guide := CanvasLayer.new()
var title_label := Label.new()
var steps := Steps.new()
var sounds := {}
var sound_players: Array[AudioStreamPlayer] = []
var tick := 0
var autoplay := false
var autoplay_tick := 0
var holding := false
## The camera looks at a point and sits a fixed offset from it. The point is `cam_fixed`, and it is drawn towards the plush (plus
## `cam_bias`) by `cam_gain` on each axis: 0 holds it still, 1 follows the plush all the way. `cam_follow` is how fast it
## catches up, so the camera glides.
var cam_offset := Vector3(0.0, 3.4, 16.5)
var cam_fixed := Vector3(0.2, 2.0, 0.0)
var cam_bias := Vector3(0.0, 0.0, 0.0)
var cam_gain := Vector2(0.25, 0.0)
var cam_follow := Vector2(4.0, 4.0)
var rig := Vector3.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_actions()
	circus = Circus.new()
	circus.build(self)
	camera = circus.camera
	camera.fov = 24.0
	_make_pad()
	jumper = Jumper.new()
	jumper.process_mode = Node.PROCESS_MODE_PAUSABLE
	jumper.position = START_AT
	add_child(jumper)
	trail = Trail.new()
	trail.process_mode = Node.PROCESS_MODE_PAUSABLE
	trail.jumper = jumper
	add_child(trail)
	effects.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(effects)
	jumper.landed.connect(_on_landed)
	pad.loaded.connect(_on_loaded)
	pad.fired.connect(_on_fired)
	_load_sounds()
	add_child(guide)
	_build_guide()
	_blob_shadow()
	set_stage(stage)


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


## The pad: a drum on a spring, a static collider at the skin's rest height and the Area3D that sees the landing.
func _make_pad() -> void:
	pad = JumpPad.new()
	pad.process_mode = Node.PROCESS_MODE_PAUSABLE
	pad.collision_layer = 0
	pad.collision_mask = Jumper.LAYER_JUMPER
	pad.position.x = PAD_X
	var slab := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = Drum.SKIN_RADIUS - 0.02
	cylinder.height = 0.08
	slab.shape = cylinder
	slab.position.y = Drum.REST_TOP
	pad.add_child(slab)
	add_child(pad)
	drum = Drum.new()
	drum.process_mode = Node.PROCESS_MODE_PAUSABLE
	drum.pad = pad
	drum.position.x = PAD_X
	add_child(drum)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var column := CylinderShape3D.new()
	column.radius = Drum.SKIN_RADIUS - 0.02
	column.height = Drum.REST_TOP
	shape.shape = column
	shape.position.y = Drum.REST_TOP * 0.5
	body.add_child(shape)
	body.set_meta(&"pad", true)
	body.position.x = PAD_X
	add_child(body)


## A soft dark blob under the plush stands in for its shadow: the plush casts none of its own.
func _blob_shadow() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0, 0, 0, 1))
	gradient.set_color(1, Color(0, 0, 0, 0))
	gradient.add_point(0.3, Color(0, 0, 0, 0.65))
	gradient.add_point(0.65, Color(0, 0, 0, 0.2))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 128
	texture.height = 128
	var blob := Decal.new()
	blob.texture_albedo = texture
	blob.size = Vector3(1.5, 3.2, 1.5)
	blob.position.y = 0.2 - blob.size.y * 0.5
	blob.lower_fade = 2.5
	blob.modulate = Color(0.04, 0.0, 0.0, 0.6)
	jumper.add_child(blob)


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
	title_label.add_theme_font_size_override(&"font_size", 26)
	title_label.add_theme_constant_override(&"outline_size", 8)
	title_label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.8))
	title_label.position = Vector2(24, 18)
	guide.add_child(title_label)
	var help := Label.new()
	help.text = "A / D run   Space hop   0-5 stage   Enter scripted run   R reset   P pause   H hide this"
	help.add_theme_font_size_override(&"font_size", 18)
	help.add_theme_constant_override(&"outline_size", 6)
	help.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.8))
	help.position = Vector2(24, 56)
	guide.add_child(help)


## Pick a stage and set everything out again.
func set_stage(value: int) -> void:
	stage = clampi(value, 0, 5)
	steps = Steps.for_stage(stage)
	pad.steps = steps
	drum.steps = steps
	jumper.steps = steps
	trail.enabled = steps.arc
	title_label.text = "Stage %d: %s" % [stage, STAGE_LABELS[stage]]
	reset()


## Back to the start: every tween stopped, everything at rest, the plush on the low ledge.
func reset() -> void:
	for action: StringName in [&"move_left", &"move_right", &"jump"]:
		Input.action_release(action)
	if holding:
		hold(false)
	pad.reset()
	drum.reset()
	jumper.respawn(START_AT)
	trail.clear()
	for child in effects.get_children():
		child.queue_free()
	for player in sound_players:
		player.stop()
	autoplay = false
	autoplay_tick = 0
	tick = 0
	rig = _focus()
	_place_camera()


## Hold the game: the tree waits, the plush keeps breathing and blinking, and started sounds play out.
func hold(on: bool) -> void:
	holding = on
	get_tree().paused = on
	jumper.plush.keep_alive(on)


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
	if code >= KEY_0 and code <= KEY_5:
		set_stage(code - KEY_0)
	elif code == KEY_R:
		reset()
	elif code == KEY_H:
		guide.visible = not guide.visible
	elif code == KEY_P:
		hold(not holding)
	elif code == KEY_ENTER or code == KEY_KP_ENTER:
		reset()
		autoplay = true


func _physics_process(delta: float) -> void:
	tick += 1
	if autoplay and not get_tree().paused:
		autoplay_tick += 1
		for row: Array in AUTOPLAY:
			if row[0] == autoplay_tick:
				if row[2]:
					Input.action_press(row[1])
				else:
					Input.action_release(row[1])
	_track_skin()
	_update_camera(delta)


## Tell the plush where the skin is while it is over the pad and near it.
func _track_skin() -> void:
	var skin := Drum.REST_TOP + pad.top
	var over := absf(jumper.global_position.x - PAD_X) < Drum.SKIN_RADIUS and jumper.global_position.y - skin < 0.8
	jumper.skin_surface = skin if over else -INF


func _focus() -> Vector3:
	var plush := jumper.global_position + cam_bias
	return Vector3(lerpf(cam_fixed.x, plush.x, cam_gain.x), lerpf(cam_fixed.y, plush.y, cam_gain.y), 0.0)


func _update_camera(delta: float) -> void:
	var goal := _focus()
	rig.x = lerpf(rig.x, goal.x, 1.0 - exp(-cam_follow.x * delta))
	rig.y = lerpf(rig.y, goal.y, 1.0 - exp(-cam_follow.y * delta))
	_place_camera()


func _place_camera() -> void:
	camera.position = rig + cam_offset
	camera.look_at(rig, Vector3.UP)


## The pad took the plush's weight.
func _on_loaded(_rider: Jumper) -> void:
	if steps.finish:
		_play(&"thump", -4.0)


## The launch: the pad fires, and the finishing touches go off.
func _on_fired(_rider: Jumper) -> void:
	if steps.jiggle and steps.finish:
		drum.ripple()
	if steps.finish:
		Effects.puff(effects, Vector3(PAD_X, 0.14, 0.4), Drum.SKIN_RADIUS + 0.1, 1.0)
		_play(&"twang", 0.0)
		_play(&"puff", -9.0)


func _on_landed(support: Object, impact: float) -> void:
	if not steps.finish or impact < 2.0:
		return
	if support != null and support.has_meta(&"ledge"):
		_play(&"land", -5.0)
