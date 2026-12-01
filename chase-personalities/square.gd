class_name Square
extends Node3D
## The market square. A plush thief runs off with a loaf and three plush bakers chase it. This script sets the scene up, reads
## the keys that pick a stage, runs the camera and answers the bakers. The lesson is in chaser.gd.

const STAGE_LABELS := ["Plain chase", "1 One line", "2 The hunter", "3 The interceptor", "4 The circler", "5 Mix them"]
## The hunter's, the interceptor's and the circler's colours: their hats, their neckerchiefs and their lines.
const BAKER_COLOURS: Array[Color] = [Color(0.92, 0.2, 0.22), Color(1.0, 0.8, 0.1), Color(0.2, 0.78, 0.42)]
## Every chasing baker this close to the thief, the circler on its ring included, and the thief gives up.
const CATCH_RADIUS := 3.4
## ...and they have it surrounded: no gap between neighbouring bakers, seen from the thief, wider than this.
const CATCH_GAP := 200.0
## The thief gives up only after it has run this far, so a chase that begins with everyone close is not over before it starts.
const CATCH_MIN_RUN := 1.5
## The camera looks at a point drawn toward the thief by `cam_gain` and sits `cam_offset` from it, high above and in front, so
## the faces still read and the paths still read as a map. `cam_glide` is how fast it catches up.
const CAMERA_OFFSET := Vector3(0.0, 11.0, 9.5)
## Where the camera stands, from the thief, for the hand-off: lower and closer, about 35 degrees down.
const PAYOFF_OFFSET := Vector3(0.0, 6.0, 8.6)
## How long it takes to get there, in seconds.
const PAYOFF_SECONDS := 1.4
const CAMERA_FOV := 34.0
## How far from the middle of the square the camera's look-at point may go, so the houses stay behind the action.
const CAMERA_REACH := Vector2(8.4, 4.8)

signal bumped(baker: Chaser)
## The thief gave up: the bearing of each chasing baker from the thief, in degrees.
signal caught_thief(bearings: Array)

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
## How far the thief has run since the last reset, in metres.
var thief_run := 0.0
var lines_on := true
var cam_offset := CAMERA_OFFSET
var cam_gain := 1.0
var cam_glide := 5.0
var cam_bias := Vector3.ZERO
## How far the camera's look-at point is drawn from the thief toward the middle of the chasing bakers, 0 to 1.
var cam_pack := 0.4
## Seconds of the thief's own velocity the camera looks ahead by.
var cam_ahead := 0.3
## The camera stands back when the chase is wider than cam_fit metres from the look-at point (and no further than cam_zoom_max).
var cam_fit := 2.2
var cam_margin := 1.4
var cam_zoom_max := 1.7
var zoom := 1.0
## 0 while the chase is on, 1 once the thief has given up: the camera comes lower and closer for the hand-off.
var payoff := 0.0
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
	thief_look.offered.connect(_on_offered)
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
	thief_run = 0.0
	payoff = 0.0
	thief.reset(Steps.thief_start(stage))
	thief_look.reset()
	var kinds := Steps.personalities(stage)
	var starts := Steps.baker_starts(stage)
	var rings := Steps.ring_starts(stage)
	for i in bakers.size():
		bakers[i].reset(starts[i], kinds[i], rings[i])
		baker_looks[i].reset()
	rig = _focus()
	zoom = _zoom_for(rig)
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
	thief_run += thief.get_real_velocity().length() * delta
	_check_caught()
	payoff = move_toward(payoff, 1.0 if thief.caught else 0.0, delta / PAYOFF_SECONDS)
	lines.refresh()
	var goal := _focus()
	rig = rig.lerp(goal, 1.0 - exp(-cam_glide * delta))
	zoom = lerpf(zoom, _zoom_for(rig), 1.0 - exp(-cam_glide * delta))
	_place_camera()


## The thief has stopped, every chasing baker is close and they have it surrounded: it gives up and holds the loaf out.
func _check_caught() -> void:
	if thief.caught or thief_run < CATCH_MIN_RUN or thief.get_real_velocity().length() > 1.0:
		return
	var bearings: Array[float] = []
	for baker in bakers:
		if baker.personality == Chaser.Personality.WAIT:
			continue
		var d := baker.position - thief.position
		if Vector2(d.x, d.z).length() >= CATCH_RADIUS:
			return
		bearings.append(rad_to_deg(atan2(d.z, d.x)))
	if bearings.size() < 3:
		return
	bearings.sort()
	var widest := 360.0 - bearings[bearings.size() - 1] + bearings[0]
	for i in range(1, bearings.size()):
		widest = maxf(widest, bearings[i] - bearings[i - 1])
	if widest > CATCH_GAP:
		return
	thief.caught = true
	caught_tick = tick
	caught_sound.play()
	caught_thief.emit(bearings)


## The thief has finished holding the loaf out: the nearest baker takes it.
func _on_offered() -> void:
	var best := -1
	var best_d := INF
	for i in bakers.size():
		if bakers[i].personality == Chaser.Personality.WAIT:
			continue
		var d := bakers[i].position.distance_to(thief.position)
		if d < best_d:
			best_d = d
			best = i
	if best >= 0:
		baker_looks[best].receive(thief_look.loaf, thief)
		thief_look.let_go()


func _chasers() -> Array[Node3D]:
	var all: Array[Node3D] = [thief]
	for baker in bakers:
		if baker.personality != Chaser.Personality.WAIT:
			all.append(baker)
	return all


## The point the camera looks at: the thief, drawn toward the middle of the chasing bakers and a little ahead of where it runs.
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
	point += thief.get_real_velocity() * cam_ahead
	point = point * cam_gain + cam_bias
	# At the hand-off the camera looks at the thief's chest.
	var eased := smoothstep(0.0, 1.0, payoff)
	point = point.lerp(thief.position + Vector3(0.0, 0.7, 0.0), eased)
	# Keep the lens off the houses at the edges.
	return Vector3(clampf(point.x, -CAMERA_REACH.x, CAMERA_REACH.x), point.y, clampf(point.z, -CAMERA_REACH.y, CAMERA_REACH.y))


## How far back the camera stands: further when the chase spreads out, so every plush stays in the picture.
func _zoom_for(focus: Vector3) -> float:
	var spread := 0.0
	for who in _chasers():
		spread = maxf(spread, Vector2(who.position.x - focus.x, who.position.z - focus.z).length())
	var wide := clampf((spread + cam_margin) / (cam_fit + cam_margin), 1.0, cam_zoom_max)
	return lerpf(wide, 1.0, smoothstep(0.0, 1.0, payoff))


func _place_camera() -> void:
	var offset := cam_offset.lerp(PAYOFF_OFFSET, smoothstep(0.0, 1.0, payoff))
	camera.position = rig + offset * zoom
	camera.look_at(rig, Vector3.UP)


func _on_touched(baker: Chaser) -> void:
	baker_looks[bakers.find(baker)].touch()
	pat.play()
	bumped.emit(baker)
