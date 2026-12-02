class_name Shop
extends Node3D
## A cosy sweet shop with a daily treat machine in the window. A plush presses the one big button and watches three drum wheels
## land on today's treat. The lesson is all in reel_stops.gd: the treat is picked on the frame of the press, before any wheel moves,
## and every wheel is planned to land on the symbol that treat needs. This file is the shop: the paw, the button, the wheels'
## turning, the sounds, the hatch and the plush's reactions.
##
## Space presses the button. 0 to 3 switch the steps on one by one (0 is the plain reveal, 3 has everything), F1 to F8 pick which
## seeded press comes next, R puts everything back, H hides this text.

signal pressed(info: Dictionary)
signal spun
signal wheel_stopped(index: int)
signal wheel_rested(index: int)
signal revealed(reward: int)

enum Phase { READY, PRESS, SPIN, WAIT_REVEAL, REVEAL, DONE }

const KEY_STAGES := {KEY_0: 0, KEY_1: 1, KEY_2: 2, KEY_3: 3}
const KEY_SEEDS := {KEY_F1: 0, KEY_F2: 1, KEY_F3: 2, KEY_F4: 3, KEY_F5: 4, KEY_F6: 5, KEY_F7: 6, KEY_F8: 7}
const STAGE_NAMES := [
	"the plain reveal: all three wheels stop on the same frame, dead",
	"step 1: offset the stops, each wheel a fraction of a second after the one beside it",
	"step 2: land with a bump, each wheel eases a little past its symbol and settles back",
	"step 3: tease the finish, when the first two match the last wheel spins longer and slows under a climbing tone",
]
const REWARD_NAMES := ["a cupcake", "a star cookie", "a gift", "a taster plate"]

const TICK := preload("res://sounds/tick.wav")
const THUNK := preload("res://sounds/thunk.wav")
const PRESS_SOUND := preload("res://sounds/press.wav")
const RISE := preload("res://sounds/rise.wav")
const CHIME := preload("res://sounds/chime.wav")
const SHOPPER_SCENE := preload("res://shopper.tscn")

## Where the plush stands, the way it is turned toward the machine (degrees), and where the machine stands.
const PLUSH_AT := Vector3(-0.9, 0.0, 0.8)
const PLUSH_TURN := 38.0
const MACHINE_AT := Vector3(0.0, 0.0, 0.0)
## The treat's journey: seconds for the hatch flap to open, for the treat to slide out onto the tray, and how long the flap
## stays open after.
const FLAP_SECONDS := 0.22
const SLIDE_SECONDS := 0.55
const REVEAL_SECONDS := 1.2
const TREAT_SCALE := 1.45
## The sounds' volumes in dB. The ratchet repeats, so it is the quietest.
const TICK_DB := -8.0
const THUNK_DB := -2.0
const PRESS_DB := -6.0
const CHIME_DB := -3.0
const TONE_DB_FROM := -20.0
const TONE_DB_TO := -9.0

@export var stage: ReelStops.Stage = ReelStops.Stage.TEASE

var scenery := SweetShop.new()
var machine := Machine.new()
var shopper: Shopper
var glints := Glints.new()
var camera := Camera3D.new()
var guide := Label.new()
var reels := ReelStops.new()
## Looks only: how much the tick's pitch wobbles and the sparkles' spread. The result never reads it.
var cosmetic := RandomNumberGenerator.new()

var tick_player := AudioStreamPlayer.new()
var thunk_players: Array[AudioStreamPlayer] = []
var press_player := AudioStreamPlayer.new()
var tone_player := AudioStreamPlayer.new()
var chime_player := AudioStreamPlayer.new()

var phase := Phase.READY
var phase_time := 0.0
var spin_time := 0.0
var seed_slot := 0
var ticks := 0
var wheel_angles: Array[float] = [0.0, 0.0, 0.0]
var wheel_speeds: Array[float] = [0.0, 0.0, 0.0]
var rest_angles: Array[float] = [0.0, 0.0, 0.0]
var last_face: Array[int] = [0, 0, 0]
var stopped: Array[bool] = [false, false, false]
var rested: Array[bool] = [false, false, false]
var treat: Node3D
var treat_reward := -1
var reveal_time := 0.0
var cam_position := Vector3.ZERO
var cam_look := Vector3.ZERO
var show_guide := true
var tone_on := false
## The button's knock plays once per press, on the tick the button reaches the bottom of its travel.
var knocked := false


func _ready() -> void:
	_environment()
	add_child(scenery)
	scenery.build()
	machine.position = MACHINE_AT
	add_child(machine)
	machine.build()
	shopper = SHOPPER_SCENE.instantiate()
	add_child(shopper)
	shopper.position = PLUSH_AT
	add_child(glints)
	add_child(camera)
	camera.current = true
	var layer := CanvasLayer.new()
	add_child(layer)
	_add_guide(layer)
	for pair in [[tick_player, TICK, TICK_DB], [press_player, PRESS_SOUND, PRESS_DB], [chime_player, CHIME, CHIME_DB], [tone_player, _looped(RISE), TONE_DB_FROM]]:
		var player: AudioStreamPlayer = pair[0]
		player.stream = pair[1]
		player.volume_db = pair[2]
		add_child(player)
	for i in 3:
		var p := AudioStreamPlayer.new()
		p.stream = THUNK
		p.volume_db = THUNK_DB
		add_child(p)
		thunk_players.append(p)
	cosmetic.seed = SweetShop.SEED
	reset()


## A copy of a recording that plays round and round (its length in samples is half its bytes: 16-bit mono).
func _looped(sound: AudioStreamWAV) -> AudioStreamWAV:
	var copy := sound.duplicate() as AudioStreamWAV
	copy.loop_mode = AudioStreamWAV.LOOP_FORWARD
	copy.loop_begin = 0
	copy.loop_end = copy.data.size() / 2
	return copy


func _environment() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#9cc4ee")
	sky_material.sky_horizon_color = Color("#ffe3c4")
	sky_material.ground_horizon_color = Color("#ffe0c0")
	sky_material.ground_bottom_color = Color("#d9a67a")
	var sky := Sky.new()
	sky.sky_material = sky_material
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#ffd9b8")
	env.ambient_light_energy = 0.32
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.82
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_strength = 0.9
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.4
	env.ssao_enabled = true
	env.ssao_radius = 0.6
	env.ssao_intensity = 1.6
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.04
	var world := WorldEnvironment.new()
	world.environment = env
	var attributes := CameraAttributesPractical.new()
	attributes.dof_blur_far_enabled = true
	attributes.dof_blur_far_distance = 7.5
	attributes.dof_blur_far_transition = 4.0
	attributes.dof_blur_amount = 0.05
	world.camera_attributes = attributes
	add_child(world)
	# A warm key from the front left that casts the soft shadows, a pink-cool fill from the right and a rim from behind.
	var key := DirectionalLight3D.new()
	key.light_color = Color("#ffdcb0")
	key.light_energy = 1.0
	key.rotation_degrees = Vector3(-42.0, -30.0, 0.0)
	key.shadow_enabled = true
	key.shadow_blur = 1.6
	key.directional_shadow_max_distance = 12.0
	add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color("#ffc58a")
	rim.light_energy = 0.55
	rim.rotation_degrees = Vector3(-18.0, 160.0, 0.0)
	rim.shadow_enabled = false
	add_child(rim)
	var fill := OmniLight3D.new()
	fill.position = Vector3(1.8, 1.8, 3.2)
	fill.light_color = Color("#ffd2dc")
	fill.light_energy = 0.3
	fill.omni_range = 9.0
	fill.shadow_enabled = false
	add_child(fill)


func _add_guide(layer: CanvasLayer) -> void:
	layer.add_child(guide)
	guide.position = Vector2(6.0, 4.0)
	guide.add_theme_font_size_override(&"font_size", 9)
	guide.add_theme_color_override(&"font_color", Color("#fff7e6"))
	guide.add_theme_color_override(&"font_outline_color", Color("#3a1d10"))
	guide.add_theme_constant_override(&"outline_size", 4)
	guide.visible = show_guide


func _update_guide() -> void:
	var seed_text := "F%d (seed %d)" % [seed_slot + 1, ReelStops.SEEDS[seed_slot]]
	guide.text = "Space: press the button   0-3: steps   F1-F8: seeded press   R: reset   H: hide\n%s\npress: %s" % [STAGE_NAMES[stage], seed_text]


## Put the machine back at the start: the wheels showing a cupcake, a star and a gift, the plush waiting by the button.
func reset() -> void:
	ticks = 0
	phase = Phase.READY
	phase_time = 0.0
	spin_time = 0.0
	reels.stage = stage
	cosmetic.seed = SweetShop.SEED
	for i in 3:
		rest_angles[i] = i * ReelStops.FACE_ANGLE
		wheel_angles[i] = rest_angles[i]
		wheel_speeds[i] = 0.0
		last_face[i] = i
		stopped[i] = false
		rested[i] = false
		machine.set_wheel(i, wheel_angles[i], 0.0)
	_clear_treat()
	glints.reset()
	machine.set_button(0.0)
	machine.set_hatch(0.0)
	reveal_time = 0.0
	tone_on = false
	knocked = false
	tone_player.stop()
	tick_player.stop()
	for p in thunk_players:
		p.stop()
	chime_player.stop()
	press_player.stop()
	shopper.reset_pose()
	shopper.button_world = machine.button_world()
	shopper.look_world = machine.button_world()
	shopper.rotation.y = deg_to_rad(PLUSH_TURN)
	_place_camera()
	_update_guide()


func _clear_treat() -> void:
	if treat != null:
		treat.queue_free()
		treat = null
	treat_reward = -1


## The camera is framed separately for a tall frame and a wide one: the same shop, a different angle and distance.
func _place_camera() -> void:
	var tall := get_viewport().get_visible_rect().size.x < get_viewport().get_visible_rect().size.y
	if cam_position == Vector3.ZERO:
		if tall:
			cam_position = Vector3(-0.38, 1.25, 4.3)
			cam_look = Vector3(-0.38, 0.56, 0.0)
			camera.fov = 38.0
			camera.keep_aspect = Camera3D.KEEP_WIDTH
		else:
			cam_position = Vector3(-0.2, 1.15, 6.0)
			cam_look = Vector3(-0.2, 0.7, 0.0)
			camera.fov = 34.0
			camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.global_position = cam_position
	camera.look_at(cam_look, Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if KEY_STAGES.has(key.keycode):
		stage = KEY_STAGES[key.keycode]
		reset()
	elif KEY_SEEDS.has(key.keycode):
		seed_slot = KEY_SEEDS[key.keycode]
		_update_guide()
	elif key.keycode == KEY_R:
		reset()
	elif key.keycode == KEY_H:
		show_guide = not show_guide
		guide.visible = show_guide
	elif key.keycode == KEY_SPACE:
		_press()


## Space: the button is pressed. THIS is the frame the treat is picked, before any wheel moves; the plush's paw has not even
## reached the button yet. A press while a reveal is under way is ignored; a press after one starts fresh.
func _press() -> void:
	if phase != Phase.READY and phase != Phase.DONE:
		return
	if phase == Phase.DONE:
		_clear_treat()
		shopper.reset_pose()
		glints.reset()
		machine.set_hatch(0.0)
	reels.stage = stage
	reels.press(ReelStops.SEEDS[seed_slot], rest_angles)
	pressed.emit({"seed": reels.seed_used, "reward": reels.reward, "symbols": reels.symbols.duplicate(), "stage": stage, "teased": reels.teased})
	for i in 3:
		stopped[i] = false
		rested[i] = false
	spin_time = 0.0
	knocked = false
	phase = Phase.PRESS
	phase_time = 0.0
	shopper.enter(Shopper.Pose.PRESS)


func _physics_process(delta: float) -> void:
	ticks += 1
	phase_time += delta
	match phase:
		Phase.PRESS:
			if phase_time >= ReelStops.PRESS_TO_SPIN:
				phase = Phase.SPIN
				spin_time = 0.0
				shopper.enter(Shopper.Pose.PEER)
				spun.emit()
		Phase.SPIN:
			spin_time += delta
			_step_wheels()
		Phase.WAIT_REVEAL:
			spin_time += delta
			_step_wheels()
			if spin_time >= reels.finished_at() + ReelStops.REVEAL_DELAY:
				_start_reveal()
		Phase.REVEAL:
			_step_reveal(delta)
	_aim_plush()
	shopper.step(delta)
	machine.set_button(shopper.press_depth)
	if not knocked and shopper.press_depth >= 1.0:
		knocked = true
		press_player.play()
	glints.step(delta)


## Turn the wheels to where the plan says they are `spin_time` seconds after they began to move, and react to what they do.
func _step_wheels() -> void:
	for i in 3:
		wheel_angles[i] = reels.angle(i, spin_time)
		wheel_speeds[i] = reels.speed(i, spin_time)
		machine.set_wheel(i, wheel_angles[i], wheel_speeds[i])
	# A ratchet tick each time the last wheel still turning passes a face: the ticks spread out as it slows.
	var ticker := -1
	for i in 3:
		if spin_time < reels.rest_at[i]:
			ticker = i
	for i in 3:
		var face := int(floor(wheel_angles[i] / ReelStops.FACE_ANGLE + 0.5))
		if i == ticker and face != last_face[i] and spin_time > 0.05:
			tick_player.pitch_scale = 1.0 + cosmetic.randf_range(-0.04, 0.04)
			tick_player.play()
		last_face[i] = face
	for i in 3:
		if not stopped[i] and spin_time >= reels.stop_at[i]:
			stopped[i] = true
			_wheel_stopped(i)
		if not rested[i] and spin_time >= reels.rest_at[i]:
			rested[i] = true
			rest_angles[i] = reels.end_angle[i]
			wheel_rested.emit(i)
	_step_tone()
	if rested[0] and rested[1] and rested[2] and phase == Phase.SPIN:
		phase = Phase.WAIT_REVEAL


func _wheel_stopped(i: int) -> void:
	var player := thunk_players[i]
	player.pitch_scale = 1.0 + 0.08 * (i - 1) + cosmetic.randf_range(-0.02, 0.02)
	player.play()
	wheel_stopped.emit(i)
	if i == 1 and reels.teased:
		shopper.enter(Shopper.Pose.BREATH)


## The climbing tone: plays from the second wheel's stop to the last wheel's, its pitch rising and its volume swelling, and
## is stopped on the frame the last wheel reaches its symbol.
func _step_tone() -> void:
	var p := reels.tone_progress(spin_time)
	if p >= 0.0:
		if not tone_on:
			tone_on = true
			tone_player.play()
		tone_player.pitch_scale = reels.tone_pitch(spin_time)
		tone_player.volume_db = lerpf(TONE_DB_FROM, TONE_DB_TO, p)
		shopper.suspense = p
	elif tone_on:
		tone_on = false
		tone_player.stop()


func _aim_plush() -> void:
	match phase:
		Phase.READY, Phase.PRESS:
			shopper.look_world = machine.button_world()
		Phase.SPIN:
			var watching := 0
			for i in 3:
				if stopped[i]:
					watching = mini(i + 1, 2)
			shopper.look_world = machine.wheel_world(watching)
		Phase.WAIT_REVEAL:
			shopper.look_world = machine.wheel_world(2)
		Phase.REVEAL, Phase.DONE:
			shopper.look_world = camera.global_position


func _start_reveal() -> void:
	phase = Phase.REVEAL
	reveal_time = 0.0
	treat_reward = reels.reward
	treat = Treats.make(reels.reward)
	treat.scale = Vector3.ONE * TREAT_SCALE
	add_child(treat)
	_place_treat(0.0)
	chime_player.play()
	shopper.enter(Shopper.Pose.DELIGHT if reels.reward == ReelStops.Reward.TASTER else Shopper.Pose.CHEER)
	revealed.emit(reels.reward)


func _place_treat(slide: float) -> void:
	var from := machine.hatch_world() + Vector3(0.0, -0.1, 0.0)
	var to := machine.tray_world()
	var along := ease(slide, -1.8)
	treat.global_position = from.lerp(to, along)
	treat.rotation.y = deg_to_rad(PLUSH_TURN * 0.0)


func _step_reveal(delta: float) -> void:
	var was := reveal_time
	reveal_time += delta
	var flap := clampf(reveal_time / FLAP_SECONDS, 0.0, 1.0) if reveal_time < FLAP_SECONDS + SLIDE_SECONDS else 1.0 - clampf((reveal_time - FLAP_SECONDS - SLIDE_SECONDS) / FLAP_SECONDS, 0.0, 1.0)
	machine.set_hatch(ease(flap, -1.6))
	_place_treat(clampf((reveal_time - FLAP_SECONDS * 0.6) / SLIDE_SECONDS, 0.0, 1.0))
	if was < FLAP_SECONDS + SLIDE_SECONDS and reveal_time >= FLAP_SECONDS + SLIDE_SECONDS:
		glints.burst(machine.tray_world() + Vector3(0.0, 0.2, 0.0), 14, 0.9, 0.09)
	if reveal_time >= REVEAL_SECONDS:
		phase = Phase.DONE
