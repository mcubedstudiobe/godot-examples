class_name Shop
extends Node3D
## A cosy sweet shop with a daily treat machine in the window. A plush presses the one big button and watches three drum wheels
## land on today's treat. The lesson is all in reel_stops.gd: the treat is picked on the frame of the press, before any wheel moves,
## and every wheel is planned to land on the symbol that treat needs. This file is the shop: the paw, the button, the wheels'
## turning, the sounds, the hatch and the plush's reactions.
##
## Space presses the button. 0 to 4 switch the steps on one by one (0 is the plain reveal, 4 has everything), F1 to F8 pick which
## seeded press comes next, R puts everything back, H hides this text.

signal pressed(info: Dictionary)
signal spun
signal wheel_stopped(index: int)
signal wheel_rested(index: int)
signal revealed(reward: int)

enum Phase { READY, PRESS, SPIN, WAIT_REVEAL, REVEAL, DONE }

const KEY_STAGES := {KEY_0: 0, KEY_1: 1, KEY_2: 2, KEY_3: 3, KEY_4: 4}
const KEY_SEEDS := {KEY_F1: 0, KEY_F2: 1, KEY_F3: 2, KEY_F4: 3, KEY_F5: 4, KEY_F6: 5, KEY_F7: 6, KEY_F8: 7}
const STAGE_NAMES := [
	"the plain reveal: all three wheels stop on the same frame, dead",
	"step 1: offset the stops, each wheel a fraction of a second after the one beside it",
	"step 2: land with a bump, each wheel eases a little past its symbol and settles back",
	"step 3: tease the finish, when the first two match the last wheel spins longer and slows under a climbing tone",
	"step 4: decide early, the treat is picked on the press frame and a ticket shows it before any wheel moves",
]
const REWARD_NAMES := ["CUPCAKE", "STAR COOKIE", "GIFT", "TASTER"]

const TICK := preload("res://sounds/tick.wav")
const THUNK := preload("res://sounds/thunk.wav")
const PRESS_SOUND := preload("res://sounds/press.wav")
const RISE := preload("res://sounds/rise.wav")
const CHIME := preload("res://sounds/chime.wav")
const SHOPPER_SCENE := preload("res://shopper.tscn")

## Where the plush stands, the way it is turned toward the machine (degrees), and where the machine stands.
const PLUSH_AT := Vector3(-1.1, 0.0, 0.5)
const PLUSH_SCALE := 0.68
const PLUSH_TURN := 38.0
const MACHINE_AT := Vector3(0.0, 0.0, 0.0)
## The treat's journey: seconds for the hatch flap to open, for the treat to slide out onto the tray, and how long the flap
## stays open after.
const FLAP_SECONDS := 0.22
const SLIDE_SECONDS := 0.55
const REVEAL_SECONDS := 2.4
const TREAT_SCALE := 2.0
## The taster plate is a wider treat, so it is shown a little smaller.
const TASTER_SCALE := 0.75
## Seconds the treat rests on its plate before the plush lifts it, and how long the lift takes.
const PLATE_HOLD := 0.5
const LIFT_SECONDS := 0.6
## Where the plush holds the treat up, in its own space: between its raised paws, beside the window and never over it.
const HELD_AT := Vector3(0.0, 1.55, 0.15)
## The treat's scale once held up.
const HELD_SCALE := 1.3
## The ticket that shows the pick (step 4): its size, and how many ticks it takes to pop in.
const TICKET_SIZE := Vector2(1.08, 0.17)
## How far above the glass its middle sits: low enough that its top stays clear of the Short's heading, never down over the wheels.
const TICKET_LIFT := 0.115
const TICKET_POP_TICKS := 8
## Seconds the ticket stays up after the press: long enough to read before any wheel moves, gone by the first wheel's stop.
const TICKET_SECONDS := 1.6
## Where it sits across the window, a little toward the plush so it never leaves a narrow frame.
const TICKET_X := -0.07
## The sounds' volumes in dB. The ratchet repeats, so it is the quietest.
const TICK_DB := -8.0
const THUNK_DB := -2.0
const PRESS_DB := -6.0
const CHIME_DB := -3.0
const TONE_DB_FROM := -20.0
const TONE_DB_TO := -9.0

@export var stage: ReelStops.Stage = ReelStops.Stage.PICK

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
var ticket: Node3D
var ticket_age := 0
var ticket_out := 0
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
	shopper.scale = Vector3.ONE * PLUSH_SCALE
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


## A copy of a recording that plays round and round. The loop ends at the recording's length in samples: the stream's own length times its
## mix rate, because the importer may compress `data`, so its byte count says nothing about the samples.
func _looped(sound: AudioStreamWAV) -> AudioStreamWAV:
	var copy := sound.duplicate() as AudioStreamWAV
	copy.loop_mode = AudioStreamWAV.LOOP_FORWARD
	copy.loop_begin = 0
	copy.loop_end = roundi(sound.get_length() * sound.mix_rate)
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
	guide.text = "Space: press the button   0-4: steps   F1-F8: seeded press   R: reset   H: hide\n%s\npress: %s" % [STAGE_NAMES[stage], seed_text]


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
	_clear_ticket()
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


## The ticket pops in on the press frame, stays up for `TICKET_SECONDS`, then pops away again, so it never lingers over the stops or
## the cheer.
func _step_ticket() -> void:
	ticket_age += 1
	var hold_ticks := roundi(TICKET_SECONDS * 60.0)
	if ticket_age > hold_ticks or phase == Phase.REVEAL or phase == Phase.DONE:
		ticket_out += 1
		ticket.scale = Vector3.ONE * lerpf(1.0, 0.0, ease(clampf(float(ticket_out) / TICKET_POP_TICKS, 0.0, 1.0), 2.0))
		if ticket_out >= TICKET_POP_TICKS:
			_clear_ticket()
		return
	ticket.scale = Vector3.ONE * lerpf(0.4, 1.0, ease(clampf(float(ticket_age) / TICKET_POP_TICKS, 0.0, 1.0), -2.0))


func _clear_ticket() -> void:
	if ticket != null:
		ticket.queue_free()
		ticket = null


## Step 4's proof on screen: a ticket above the window that names the picked treat. It is made on the press frame, before any
## wheel moves, and only reads the pick; nothing about the wheels depends on it.
func _show_ticket() -> void:
	ticket = Node3D.new()
	var card := MeshInstance3D.new()
	card.mesh = RoundedBox.mesh(Vector3(TICKET_SIZE.x, TICKET_SIZE.y, 0.03), 0.04, 4)
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color("#fff4dc")
	paper.roughness = 0.6
	paper.emission_enabled = true
	paper.emission = Color("#fff0cc")
	paper.emission_energy_multiplier = 0.25
	card.material_override = paper
	ticket.add_child(card)
	var edge := MeshInstance3D.new()
	edge.mesh = RoundedBox.mesh(Vector3(TICKET_SIZE.x + 0.05, TICKET_SIZE.y + 0.05, 0.02), 0.05, 4)
	var rim := StandardMaterial3D.new()
	rim.albedo_color = Color("#ef5b86")
	rim.roughness = 0.5
	edge.material_override = rim
	edge.position.z = -0.012
	ticket.add_child(edge)
	var label := Label3D.new()
	label.text = "PICKED: %s" % REWARD_NAMES[reels.reward]
	label.font_size = 48
	label.pixel_size = 0.00155
	label.modulate = Color("#3a1d10")
	label.outline_size = 0
	label.position = Vector3(0.1, 0.0, 0.02)
	ticket.add_child(label)
	var icon := Treats.make(reels.reward)
	icon.scale = Vector3.ONE * (0.42 if reels.reward != ReelStops.Reward.TASTER else 0.3)
	icon.position = Vector3(-TICKET_SIZE.x * 0.5 + 0.15, -0.075, 0.05)
	ticket.add_child(icon)
	add_child(ticket)
	ticket.global_position = machine.to_global(Vector3(TICKET_X, Machine.WINDOW_BOTTOM + Machine.WINDOW.y + TICKET_LIFT, Machine.FRONT + 0.12))
	ticket_age = 0
	ticket_out = 0
	ticket.scale = Vector3.ONE * 0.4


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
			cam_position = Vector3(-0.38, 0.93, 3.7)
			cam_look = Vector3(-0.38, 0.6, 0.0)
			camera.fov = 38.0
			camera.keep_aspect = Camera3D.KEEP_WIDTH
		else:
			cam_position = Vector3(-0.33, 0.81, 4.6)
			cam_look = Vector3(-0.33, 0.72, 0.0)
			camera.fov = 31.5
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
	_clear_ticket()
	if stage >= ReelStops.Stage.PICK:
		_show_ticket()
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
		Phase.DONE:
			_face_camera(delta)
			if treat != null:
				_place_treat()
	if ticket != null:
		_step_ticket()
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
		Phase.REVEAL:
			shopper.look_world = treat.global_position if reveal_time < _lift_at() else camera.global_position
		Phase.DONE:
			shopper.look_world = camera.global_position


func _start_reveal() -> void:
	phase = Phase.REVEAL
	reveal_time = 0.0
	treat_reward = reels.reward
	treat = Treats.make(reels.reward)
	treat.scale = Vector3.ONE * _treat_scale()
	add_child(treat)
	_place_treat()
	chime_player.play()
	shopper.suspense = 0.0
	shopper.enter(Shopper.Pose.PEER)
	revealed.emit(reels.reward)


func _treat_scale() -> float:
	return TREAT_SCALE * (TASTER_SCALE if reels.reward == ReelStops.Reward.TASTER else 1.0)


## The treat's journey: out of the hatch onto its plate, a rest, then up into the plush's raised paws beside the window.
func _place_treat() -> void:
	var slide := clampf((reveal_time - FLAP_SECONDS * 0.6) / SLIDE_SECONDS, 0.0, 1.0)
	var lift := clampf((reveal_time - _lift_at()) / LIFT_SECONDS, 0.0, 1.0)
	var from := machine.hatch_world() + Vector3(0.0, -0.1, 0.0)
	var plate := machine.tray_world()
	var at := from.lerp(plate, ease(slide, -1.8))
	if lift > 0.0:
		var held := shopper.to_global(HELD_AT)
		at = plate.lerp(held, ease(lift, -1.6)) + Vector3(0.0, sin(lift * PI) * 0.12, 0.0)
	treat.global_position = at
	treat.scale = Vector3.ONE * lerpf(_treat_scale(), HELD_SCALE * (TASTER_SCALE if reels.reward == ReelStops.Reward.TASTER else 1.0), ease(lift, -1.6))


## Once the treat is up the plush turns square to the camera, so its face and its raised paws read from the front.
func _face_camera(delta: float) -> void:
	if reveal_time < _lift_at():
		return
	var to_camera := camera.global_position - shopper.global_position
	shopper.rotation.y = lerp_angle(shopper.rotation.y, atan2(to_camera.x, to_camera.z), 1.0 - exp(-delta * 6.0))


func _lift_at() -> float:
	return FLAP_SECONDS + SLIDE_SECONDS + PLATE_HOLD


func _step_reveal(delta: float) -> void:
	var was := reveal_time
	reveal_time += delta
	var shut := FLAP_SECONDS + SLIDE_SECONDS
	var flap := clampf(reveal_time / FLAP_SECONDS, 0.0, 1.0) if reveal_time < shut else 1.0 - clampf((reveal_time - shut) / FLAP_SECONDS, 0.0, 1.0)
	machine.set_hatch(ease(flap, -1.6))
	_place_treat()
	_face_camera(delta)
	if was < shut and reveal_time >= shut:
		glints.burst(machine.tray_world() + Vector3(0.0, 0.2, 0.0), 14, 0.9, 0.09)
	if was < _lift_at() and reveal_time >= _lift_at():
		shopper.enter(Shopper.Pose.CHEER)
	if was < _lift_at() + LIFT_SECONDS and reveal_time >= _lift_at() + LIFT_SECONDS:
		glints.burst(treat.global_position, 12, 0.7, 0.08)
	if reveal_time >= REVEAL_SECONDS:
		phase = Phase.DONE
