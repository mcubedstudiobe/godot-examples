class_name Square
extends Node3D
## The market square. A plush thief runs off with a loaf and three plush bakers chase it. This script sets the scene up, reads
## the keys that pick a stage, runs the camera and answers the bakers. The lesson is in chaser.gd.

const THIEF_START := Vector3(-2.0, 0.0, 3.6)
const BAKER_START: Array[Vector3] = [Vector3(-5.8, 0.0, 1.8), Vector3(-6.6, 0.0, 2.6), Vector3(-5.8, 0.0, 3.4)]
const RING_START: Array[float] = [0.0, 2.1, 0.3]
const STAGE_LABELS := ["Plain chase", "1 One line", "2 The hunter", "3 The interceptor", "4 The circler", "5 Mix them"]
## The hunter's, the interceptor's and the circler's colours: their hats, their neckerchiefs and their lines.
const BAKER_COLOURS: Array[Color] = [Color(0.92, 0.2, 0.22), Color(1.0, 0.8, 0.1), Color(0.2, 0.78, 0.42)]
## Every chasing baker this close to the thief, the circler on its ring included, and the thief gives up.
const CATCH_RADIUS := 3.4
## The camera looks at a point drawn toward the thief by `cam_gain` and sits `cam_offset` from it, high above and in front, so
## the faces still read and the paths still read as a map. `cam_glide` is how fast it catches up.
const CAMERA_OFFSET := Vector3(0.0, 11.8, 9.0)
const CAMERA_FOV := 34.0
## How far from the middle of the square the camera's look-at point may go, so the houses stay behind the action.
const CAMERA_REACH := Vector2(7.6, 4.6)

signal bumped(baker: Chaser)

## Three small sounds: a baker touching the thief, the thief giving up, and a stage being picked.
const SOUND_PAT := "res://sounds/pat.wav"
const SOUND_CAUGHT := "res://sounds/caught.wav"
const SOUND_TICK := "res://sounds/tick.wav"
const PAT_DB := -5.0
const CAUGHT_DB := -3.0
const TICK_DB := -9.0

@export var stage := 0

var scenery := Scenery.new()
var plaza := Plaza.new()
var thief: Thief
var thief_look: ThiefLook
var bakers: Array[Chaser] = []
var baker_looks: Array[Baker] = []
var lines := DebugLines.new()
var camera := Camera3D.new()
var guide := CanvasLayer.new()
var title_label := Label.new()
var tick := 0
var pat := AudioStreamPlayer.new()
var caught_sound := AudioStreamPlayer.new()
var tick_sound := AudioStreamPlayer.new()
var caught_tick := -1
var lines_on := true
var cam_offset := CAMERA_OFFSET
var cam_gain := 1.0
var cam_glide := 5.0
var cam_bias := Vector3.ZERO
## How far the camera's look-at point is drawn from the thief toward the middle of the chasing bakers, 0 to 1.
var cam_pack := 0.4
var rig := Vector3.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_actions()
	scenery.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(scenery)
	scenery.build()
	plaza.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(plaza)
	plaza.build()
	thief = Thief.new()
	thief.process_mode = Node.PROCESS_MODE_PAUSABLE
	thief.process_physics_priority = -10
	add_child(thief)
	thief_look = ThiefLook.new()
	thief_look.thief = thief
	thief.add_child(thief_look)
	for i in 3:
		var baker := Chaser.new()
		baker.process_mode = Node.PROCESS_MODE_PAUSABLE
		baker.player = thief
		baker.touched.connect(_on_touched)
		add_child(baker)
		bakers.append(baker)
		var look := Baker.new()
		look.chaser = baker
		look.thief = thief
		look.colour = BAKER_COLOURS[i]
		baker.add_child(look)
		baker_looks.append(look)
	lines.process_mode = Node.PROCESS_MODE_PAUSABLE
	lines.square = self
	add_child(lines)
	camera.fov = CAMERA_FOV
	camera.current = true
	add_child(camera)
	for pair in [[pat, SOUND_PAT, PAT_DB], [caught_sound, SOUND_CAUGHT, CAUGHT_DB], [tick_sound, SOUND_TICK, TICK_DB]]:
		var player: AudioStreamPlayer = pair[0]
		player.stream = load(pair[1])
		player.volume_db = pair[2]
		add_child(player)
	add_child(guide)
	_build_guide()
	set_stage(stage)


func _make_actions() -> void:
	var map := {
		&"move_left": [KEY_A, KEY_LEFT],
		&"move_right": [KEY_D, KEY_RIGHT],
		&"move_up": [KEY_W, KEY_UP],
		&"move_down": [KEY_S, KEY_DOWN],
		&"sneak": [KEY_SHIFT],
	}
	for action: StringName in map:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for code: Key in map[action]:
			var event := InputEventKey.new()
			event.physical_keycode = code
			InputMap.action_add_event(action, event)


func _build_guide() -> void:
	title_label.add_theme_font_size_override(&"font_size", 26)
	title_label.add_theme_constant_override(&"outline_size", 8)
	title_label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.8))
	title_label.position = Vector2(24, 18)
	guide.add_child(title_label)
	var help := Label.new()
	help.text = "WASD or arrows run   Shift tiptoe   0-5 stage   L lines   R reset   H hide this"
	help.add_theme_font_size_override(&"font_size", 18)
	help.add_theme_constant_override(&"outline_size", 6)
	help.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.8))
	help.position = Vector2(24, 56)
	guide.add_child(help)


## Pick a stage and set the square out again.
func set_stage(value: int) -> void:
	stage = clampi(value, 0, 5)
	title_label.text = "Stage %d: %s" % [stage, STAGE_LABELS[stage]]
	tick_sound.play()
	reset()


## Back to the start: everyone where they began, nothing remembered.
func reset() -> void:
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down", &"sneak"]:
		Input.action_release(action)
	tick = 0
	caught_tick = -1
	thief.reset(THIEF_START)
	thief_look.reset()
	var kinds := Steps.personalities(stage)
	for i in bakers.size():
		bakers[i].reset(BAKER_START[i], kinds[i], RING_START[i])
		baker_looks[i].reset()
	rig = _focus()
	_place_camera()
	lines.refresh()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
	if code >= KEY_0 and code <= KEY_5:
		set_stage(code - KEY_0)
	elif code == KEY_R:
		reset()
	elif code == KEY_L:
		lines_on = not lines_on
	elif code == KEY_H:
		guide.visible = not guide.visible


func _physics_process(delta: float) -> void:
	tick += 1
	_check_caught()
	lines.refresh()
	var goal := _focus()
	rig = rig.lerp(goal, 1.0 - exp(-cam_glide * delta))
	_place_camera()


## Every chasing baker is close, and the thief gives up.
func _check_caught() -> void:
	if thief.caught:
		return
	var chasing := 0
	var close := 0
	for baker in bakers:
		if baker.personality == Chaser.Personality.WAIT:
			continue
		chasing += 1
		if baker.position.distance_to(thief.position) < CATCH_RADIUS:
			close += 1
	if chasing >= 3 and close == chasing:
		thief.caught = true
		caught_tick = tick
		caught_sound.play()


func _focus() -> Vector3:
	var chasing := Vector3.ZERO
	var count := 0
	for baker in bakers:
		if baker.personality != Chaser.Personality.WAIT:
			chasing += baker.position
			count += 1
	var point := thief.position
	if count > 0:
		point = point.lerp(chasing / count, cam_pack)
	point = point * cam_gain + cam_bias
	# Keep the lens off the houses at the edges.
	return Vector3(clampf(point.x, -CAMERA_REACH.x, CAMERA_REACH.x), point.y, clampf(point.z, -CAMERA_REACH.y, CAMERA_REACH.y))


func _place_camera() -> void:
	camera.position = rig + cam_offset
	camera.look_at(rig, Vector3.UP)


func _on_touched(baker: Chaser) -> void:
	baker_looks[bakers.find(baker)].touch()
	pat.play()
	bumped.emit(baker)
