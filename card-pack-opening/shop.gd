class_name Shop
extends Node3D
## The game-shop table at night. A foil pack sits beside a plush on a stool. Press Space to open it, then Space again
## to turn each card over. Press 0 for the plain version (the five cards just appear), then 1 to 5 to add each step
## on top of the one before:
##   1  the pack shakes harder and harder, with light leaking from its edges
##   2  it tears into two halves in a burst of light
##   3  the cards are dealt face down into an arc
##   4  one colour per rarity tier: the card's rim, its glow and its particles
##   5  a card turns by squashing its width to zero, and the reveal is sorted so the rarest turns last
##
## This file is the flow. The lessons are in pack.gd (the shake and the halves), tiers.gd (the colours) and card.gd
## (the turn).

enum Stage { PLAIN, SHAKE, RIP, DEAL, COLOUR, TURN }
enum State { READY, SHAKING, RIPPING, DEALING, TURNING, DONE }

signal pack_opened
signal ripped
signal dealt(index: int)
signal landed(index: int)
signal revealed(index: int, tier: int)

const KEY_STAGES := {KEY_0: Stage.PLAIN, KEY_1: Stage.SHAKE, KEY_2: Stage.RIP, KEY_3: Stage.DEAL, KEY_4: Stage.COLOUR, KEY_5: Stage.TURN}
const STAGE_NAMES := [
	"the plain version: five cards just appear",
	"step 1: the pack shakes harder and harder, with light leaking from its edges",
	"step 2: the pack tears into two halves in a burst of light",
	"step 3: the cards are dealt face down into an arc",
	"step 4: one colour per tier on the card's rim, glow and particles",
	"step 5: a turn that squashes the width to zero, and the rarest card turns last",
]
## The hand is drawn from this seed, so the same five cards come out in the same places every run.
const SEED := 4
const CARD_COUNT := 5

## Where things sit on the table (y = 0 is the table top).
const PACK_AT := Vector3(-0.32, 0.43, -0.05)
## The pack is a little bigger than a card, so it reads from the camera.
const PACK_SCALE := 1.3
const PACK_LEAN_DEGREES := -7.0
const STOOL_AT := Vector3(0.5, 0.0, -0.52)
const SEAT_HEIGHT := 0.34
## The plush and its stool are a toy next to the cards: this much bigger than life-size.
const PLUSH_SCALE := 1.15
const PLUSH_YAW_DEGREES := -12.0
## The arc the cards are dealt into.
## A fan: the cards sit on an arc whose middle is furthest from the camera, so the middle card is highest on screen
## and the outer ones are lower, and each is turned a little outward like cards held in a hand.
const ARC_CENTRE := Vector3(0.1, 0.0, 1.0)
const ARC_RADIUS := 1.05
const ARC_SPAN_DEGREES := 34.0
const FAN_ROLL_DEGREES := 10.0
const CARD_LEAN_DEGREES := 52.0

## Step three: each card travels this long, one after another, this far apart.
const DEAL_START_DELAY := 0.2
const DEAL_SECONDS := 0.42
const DEAL_GAP := 0.3
const DEAL_LIFT := 0.3

## Step two's burst of light: it rises and falls over these seconds and never goes brighter than the peak.
const BURST_RISE_SECONDS := 0.12
const BURST_FALL_SECONDS := 0.6
const BURST_PEAK := 1.0
const BURST_LIGHT := 1.5
const BURST_SPARKS := 90
## A card's glow flares to its tier's strength when it turns, then settles to this share of it.
## A reveal's light and glow come up over a few frames, never in one: a one-frame flash is a photosensitivity risk.
const GLOW_RISE_SECONDS := 0.14
const GLOW_FLARE_SECONDS := 0.5
const GLOW_SETTLE := 0.6

var stage: Stage = Stage.TURN
var state := State.READY
var tick := 0
var time_in_state := 0.0

var scenery := Scenery.new()
var camera := Camera3D.new()
var plush: Watcher
var pack := Pack.new()
var stool: Node3D
var cards: Array[Card] = []
var hand: Array[int] = [] ## the tier of the card in each slot, drawn from SEED
var reveal_order: Array[int] = []
var revealed_count := 0
var deal_started: Array[int] = []
var deal_landed: Array[int] = []
var deal_tweens: Array[Tween] = []
var glow_age: Array[float] = []
var burst_age := -1.0
var burst_halo := MeshInstance3D.new()
var burst_halo_material := ShaderMaterial.new()
var burst_light := OmniLight3D.new()
var reveal_light := OmniLight3D.new()
var reveal_light_age := -1.0
var reveal_light_peak := 0.0
var burst_sparks := Sparks.new()
var card_sparks: Array[Sparks] = []
var sounds := Sfx.new()
var guide := Label.new()
var cam_position := Vector3(0.1, 1.05, 2.9)
var cam_look := Vector3(0.1, 0.32, 0.0)
var cam_fov := 41.0


func _ready() -> void:
	add_child(scenery)
	scenery.build()
	stool = Props.make_stool(Color("#c4463e"), Color("#3a2216"), SEAT_HEIGHT)
	stool.position = STOOL_AT
	stool.scale = Vector3.ONE * PLUSH_SCALE
	add_child(stool)
	plush = load("res://watcher.tscn").instantiate()
	plush.position = STOOL_AT + Vector3(0.0, (SEAT_HEIGHT - 0.3) * PLUSH_SCALE, 0.0)
	plush.scale = Vector3.ONE * PLUSH_SCALE
	plush.rotation_degrees.y = PLUSH_YAW_DEGREES
	add_child(plush)
	pack.rest_position = PACK_AT
	pack.position = PACK_AT
	pack.rotation_degrees.x = PACK_LEAN_DEGREES
	pack.scale = Vector3.ONE * PACK_SCALE
	add_child(pack)
	_make_cards()
	_make_lights()
	add_child(sounds)
	add_child(camera)
	camera.current = true
	camera.attributes = scenery.camera_attributes
	var layer := CanvasLayer.new()
	add_child(layer)
	_add_guide(layer)
	var portrait := get_viewport().get_visible_rect().size.aspect() < 1.0
	if portrait:
		camera.keep_aspect = Camera3D.KEEP_WIDTH
		cam_fov = 40.0
		cam_position = Vector3(0.3, 1.08, 3.3)
		cam_look = Vector3(0.3, 0.28, 0.0)
	else:
		cam_fov = 27.0
		cam_position = Vector3(0.15, 1.05, 4.2)
		cam_look = Vector3(0.15, 0.58, 0.0)
	reset()


func _make_cards() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	hand = [0, 1, 2, 3, 4]
	for i in range(hand.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := hand[i]
		hand[i] = hand[j]
		hand[j] = swap
	for i in CARD_COUNT:
		var card := Card.new()
		add_child(card)
		card.setup(hand[i], hand[i])
		cards.append(card)
		card.swapped.connect(_on_card_swapped.bind(i))
		var sparks := Sparks.new()
		# A card's sparks rise from behind its top edge, so they frame the card and never cross its face.
		sparks.process.direction = Vector3(0.0, 1.0, -0.6)
		sparks.process.spread = 50.0
		add_child(sparks)
		card_sparks.append(sparks)
		glow_age.append(-1.0)
		deal_started.append(-1)
		deal_landed.append(-1)
		deal_tweens.append(null)
	burst_sparks.amount = 128
	add_child(burst_sparks)
	reveal_order = _sorted_order()


func _make_lights() -> void:
	burst_halo_material.shader = Pack.HALO_SHADER
	burst_halo_material.set_shader_parameter(&"radii", Vector2(0.55, 0.55))
	burst_halo_material.set_shader_parameter(&"tint", Color(1.0, 0.86, 0.55))
	burst_halo.mesh = QuadMesh.new()
	(burst_halo.mesh as QuadMesh).size = Vector2(2.8, 2.8)
	burst_halo.material_override = burst_halo_material
	burst_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	burst_halo.visible = false
	add_child(burst_halo)
	burst_light.light_color = Color(1.0, 0.86, 0.55)
	burst_light.omni_range = 3.0
	burst_light.light_energy = 0.0
	burst_light.shadow_enabled = false
	add_child(burst_light)
	reveal_light.omni_range = 2.5
	reveal_light.light_energy = 0.0
	reveal_light.shadow_enabled = false
	add_child(reveal_light)


func _add_guide(layer: CanvasLayer) -> void:
	guide.position = Vector2(12.0, 8.0)
	guide.add_theme_font_size_override(&"font_size", 16)
	guide.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	guide.add_theme_constant_override(&"outline_size", 5)
	layer.add_child(guide)


## Start again at the current step.
func reset() -> void:
	for tween in deal_tweens:
		if tween != null and tween.is_valid():
			tween.kill()
	state = State.READY
	tick = 0
	time_in_state = 0.0
	revealed_count = 0
	burst_age = -1.0
	reveal_light_age = -1.0
	reveal_light.light_energy = 0.0
	burst_light.light_energy = 0.0
	burst_halo.visible = false
	reveal_order = _sorted_order() if stage >= Stage.TURN else _slot_order()
	pack.reset()
	pack.visible = stage != Stage.PLAIN
	pack.rotation_degrees.x = PACK_LEAN_DEGREES
	for i in cards.size():
		var card := cards[i]
		card.visible = false
		card.face_up = false
		card.coloured = stage >= Stage.COLOUR
		card.scale = Vector3.ONE
		card.set_glow(0.0)
		card.setup(hand[i], hand[i])
		card.apply()
		card.position = _stack_position(i)
		card.rotation_degrees = Vector3(PACK_LEAN_DEGREES, 0.0, 0.0)
		glow_age[i] = -1.0
		deal_started[i] = -1
		deal_landed[i] = -1
		deal_tweens[i] = null
		card_sparks[i].emitting = false
	plush.reset_pose()
	plush.be_bored(stage == Stage.PLAIN)
	_place_camera()
	_update_guide()


func _place_camera() -> void:
	camera.fov = cam_fov
	camera.global_position = cam_position
	camera.look_at(cam_look, Vector3.UP)


func _update_guide() -> void:
	guide.text = "Space: open the pack, then turn the next card    0 to 5: add a step    R: reset    H: hide this\nstep %d  ·  %s" % [stage, STAGE_NAMES[stage]]


## The tier of each slot's card, left to right, as drawn.
func _slot_order() -> Array[int]:
	var order: Array[int] = []
	for i in CARD_COUNT:
		order.append(i)
	return order


## Step five's order: the slots sorted by tier, so the rarest turns over last.
func _sorted_order() -> Array[int]:
	var order := _slot_order()
	order.sort_custom(func(a: int, b: int) -> bool: return hand[a] < hand[b])
	return order


## Where card `i` ends up in the fan: on the arc, the middle one furthest back and highest on screen, each turned
## toward the arc's centre and rolled a little outward.
func slot_transform(i: int) -> Transform3D:
	var t := lerpf(-1.0, 1.0, float(i) / float(CARD_COUNT - 1))
	var angle := deg_to_rad(t * ARC_SPAN_DEGREES)
	var at := ARC_CENTRE + Vector3(sin(angle) * ARC_RADIUS, 0.0, -cos(angle) * ARC_RADIUS)
	at.y = Card.SIZE.y * 0.5 * cos(deg_to_rad(CARD_LEAN_DEGREES)) + 0.006
	var turn := Basis(Vector3.UP, -angle) * Basis(Vector3.RIGHT, deg_to_rad(-CARD_LEAN_DEGREES)) * Basis(Vector3.BACK, deg_to_rad(-t * FAN_ROLL_DEGREES))
	return Transform3D(turn, at)


func _stack_position(i: int) -> Vector3:
	return PACK_AT + Vector3(0.0, -0.02, -0.005 * float(i + 1) + 0.0)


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
		_press()


## Space: open the pack, or turn the next card.
func _press() -> void:
	match state:
		State.READY:
			if stage == Stage.PLAIN:
				_pop_in()
			else:
				state = State.SHAKING
				time_in_state = 0.0
				sounds.play(&"crinkle")
				pack_opened.emit()
		State.TURNING:
			_turn_next()


func _physics_process(delta: float) -> void:
	tick += 1
	plush.step(delta)
	time_in_state += delta
	match state:
		State.SHAKING:
			pack.shake_at(time_in_state)
			plush.watch_pack(pack.leak)
			sounds.set_crinkle(pack.leak)
			if time_in_state >= Pack.SHAKE_SECONDS:
				_open()
		State.RIPPING:
			pack.rip_at(time_in_state / Pack.RIP_SECONDS)
			if time_in_state >= Pack.RIP_SECONDS + DEAL_START_DELAY:
				_after_rip()
	_step_burst(delta)
	_step_glows(delta)


## The shake is over. Step one alone just swaps the pack for the cards; from step two the pack tears.
func _open() -> void:
	sounds.stop(&"crinkle")
	if stage == Stage.SHAKE:
		pack.visible = false
		_pop_in()
		return
	state = State.RIPPING
	time_in_state = 0.0
	burst_age = 0.0
	burst_sparks.global_position = PACK_AT
	burst_sparks.burst(Color(2.2, 1.7, 0.9), BURST_SPARKS, 11)
	sounds.play(&"rip")
	ripped.emit()


func _after_rip() -> void:
	pack.visible = false
	if stage == Stage.RIP:
		_pop_in()
		return
	state = State.DEALING
	time_in_state = 0.0
	_deal()


## The plain way to open a pack: all five cards appear at once, face up, where they will sit.
func _pop_in() -> void:
	for i in cards.size():
		var card := cards[i]
		var slot := slot_transform(i)
		card.transform = slot
		card.show_face()
		card.visible = true
	state = State.DONE
	plush.settle()


## Step three: each card travels from the pack to its place in the arc, face down, one after another.
func _deal() -> void:
	for i in cards.size():
		var card := cards[i]
		card.visible = true
		card.face_up = false
		card.apply()
		var from := Transform3D(Basis.from_euler(Vector3(deg_to_rad(PACK_LEAN_DEGREES), 0.0, 0.0)), _stack_position(i))
		card.transform = from
		var to := slot_transform(i)
		var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		deal_tweens[i] = tween
		tween.tween_interval(DEAL_START_DELAY * 0.0 + float(i) * DEAL_GAP)
		tween.tween_callback(_on_deal_start.bind(i))
		tween.tween_method(_deal_step.bind(i, from, to), 0.0, 1.0, DEAL_SECONDS)
		tween.tween_callback(_on_deal_land.bind(i))


func _deal_step(t: float, i: int, from: Transform3D, to: Transform3D) -> void:
	var e := ease(t, -2.0)
	var at := from.origin.lerp(to.origin, e)
	at.y += sin(t * PI) * DEAL_LIFT
	var basis := from.basis.slerp(to.basis, e)
	cards[i].transform = Transform3D(basis, at)


func _on_deal_start(i: int) -> void:
	deal_started[i] = tick
	sounds.play(&"flick")
	dealt.emit(i)


func _on_deal_land(i: int) -> void:
	deal_landed[i] = tick
	cards[i].transform = slot_transform(i)
	landed.emit(i)
	if i == cards.size() - 1:
		state = State.TURNING
		time_in_state = 0.0
		plush.settle()


## Turn the next card in the reveal order. Before step five the card swaps its face at once; from step five it turns.
func _turn_next() -> void:
	if revealed_count >= cards.size():
		return
	var i := reveal_order[revealed_count]
	revealed_count += 1
	var card := cards[i]
	if stage >= Stage.TURN:
		card.flip()
		sounds.play(&"turn")
	else:
		card.show_face()
		_on_card_swapped(card, i)
	if revealed_count >= cards.size():
		state = State.DONE


## The card's face is showing now: glow, sparks, the chime and the plush's reaction.
func _on_card_swapped(card: Card, i: int) -> void:
	var tier := card.tier
	if stage >= Stage.COLOUR:
		card.set_glow(0.0)
		glow_age[i] = 0.0
		card_sparks[i].global_position = card.global_position + Vector3(0.0, 0.27, -0.14)
		card_sparks[i].burst(Tiers.COLOURS[tier] * 1.6, Tiers.SPARKS[tier], 100 + i)
		reveal_light.light_color = Tiers.COLOURS[tier]
		reveal_light.global_position = card.global_position + Vector3(0.0, 0.3, 0.45)
		reveal_light_peak = 0.0
		reveal_light_age = 0.0
	if tier >= 2:
		sounds.play(&"chime_big" if tier == Tiers.NAMES.size() - 1 else &"chime", 1.0 + 0.06 * float(tier))
	plush.react(tier)
	revealed.emit(i, tier)


func _step_burst(delta: float) -> void:
	var level := 0.0
	if burst_age >= 0.0:
		burst_age += delta
		if burst_age < BURST_RISE_SECONDS:
			level = smoothstep(0.0, 1.0, burst_age / BURST_RISE_SECONDS)
		else:
			level = 1.0 - smoothstep(0.0, 1.0, (burst_age - BURST_RISE_SECONDS) / BURST_FALL_SECONDS)
		if burst_age > BURST_RISE_SECONDS + BURST_FALL_SECONDS:
			burst_age = -1.0
			level = 0.0
	burst_level = level * BURST_PEAK
	burst_halo.visible = level > 0.001
	burst_halo.global_position = PACK_AT + Vector3(0.0, 0.0, -0.1)
	burst_halo_material.set_shader_parameter(&"strength", burst_level * 0.55)
	burst_light.global_position = PACK_AT + Vector3(0.0, 0.1, 0.5)
	burst_light.light_energy = burst_level * BURST_LIGHT
	if reveal_light_age >= 0.0:
		reveal_light_age += delta
		reveal_light.light_energy = reveal_light_peak * smoothstep(0.0, 1.0, reveal_light_age / GLOW_RISE_SECONDS) * (1.0 - smoothstep(0.0, 1.0, reveal_light_age / 0.9))
		if reveal_light_age > 0.9:
			reveal_light_age = -1.0
			reveal_light.light_energy = 0.0


func _step_glows(delta: float) -> void:
	for i in cards.size():
		if glow_age[i] < 0.0:
			continue
		glow_age[i] += delta
		var flare := 1.0 - smoothstep(0.0, 1.0, glow_age[i] / GLOW_FLARE_SECONDS)
		var strength := Tiers.GLOW[cards[i].tier]
		var rise := smoothstep(0.0, 1.0, glow_age[i] / GLOW_RISE_SECONDS)
		cards[i].set_glow(strength * lerpf(GLOW_SETTLE, 1.0, flare) * rise)


var burst_level := 0.0
