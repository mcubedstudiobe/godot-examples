class_name JuicyButton
extends Button
## One menu button, and the whole lesson. Every step reads a flag from Juice, so the same button
## can be plain, or can have any steps switched on.

## Steps zero and two: how big a highlighted button gets, and how long each kind of grow takes.
const HOVER_SCALE := 1.12
const PLAIN_TIME := 0.16
const ELASTIC_TIME := 0.7
## Step three: how far a press squashes the button, how fast, and how long the bounce back takes.
const PRESS_SCALE := 0.90
const PRESS_TIME := 0.06
const BOUNCE_TIME := 0.45
## Step four: the pitch of each sound is 1.0 plus or minus this much, drawn from a seeded generator.
const PITCH_JITTER := 0.07
const TICK_DB := -4.0
const CLICK_DB := -3.0
const SOUND_SEED := 20261130

const TICK := preload("res://sounds/tick.wav")
const CLICK := preload("res://sounds/click.wav")

## Raised when the button becomes highlighted (by the mouse or by pad focus) and when it is pressed.
signal lit_changed(button: JuicyButton, is_lit: bool)
signal clicked(button: JuicyButton)

## True while a gamepad drives the menu: then only focus lights a button, and a mouse that was left
## resting on one does not.
static var gamepad := false
static var rng := RandomNumberGenerator.new()

var lit := false
var tween: Tween
var tick_player := AudioStreamPlayer.new()
var click_player := AudioStreamPlayer.new()


static func reseed() -> void:
	rng.seed = SOUND_SEED


func _ready() -> void:
	tick_player.stream = TICK
	tick_player.volume_db = TICK_DB
	click_player.stream = CLICK
	click_player.volume_db = CLICK_DB
	add_child(tick_player)
	add_child(click_player)
	# Step one: keep the pivot in the middle however the layout resizes the button.
	resized.connect(_centre_pivot)
	_centre_pivot()
	mouse_entered.connect(_refresh)
	mouse_exited.connect(_refresh)
	# Step five: focus_entered does what mouse_entered does, so a gamepad gets the same response.
	focus_entered.connect(_on_focus_changed)
	focus_exited.connect(_on_focus_changed)
	button_down.connect(_press)
	button_up.connect(_release)


## Step one. pivot_offset is the point a scale or rotation turns around. It starts at the top-left
## corner, so a button that scales grows out of that corner unless the pivot moves to the middle.
func _centre_pivot() -> void:
	pivot_offset = Vector2.ZERO
	if Juice.pivot:
		pivot_offset = size / 2.0


func _on_focus_changed() -> void:
	if Juice.focus:
		_refresh()


## Light or unlight the button. A click also gives it focus, so in mouse mode only the mouse counts.
func _refresh() -> void:
	var want := has_focus() if gamepad else is_hovered()
	if want == lit:
		return
	lit = want
	lit_changed.emit(self, lit)
	if lit and Juice.sound:
		_play(tick_player)
	if Juice.grow:
		_shade_to(1.0 if lit else 0.0)
		_grow(HOVER_SCALE if lit else 1.0)


## Step two: grow with an elastic tween, which overshoots the size and wobbles into place. Before
## step two the same grow is a plain ease, which just stops.
func _grow(target: float) -> void:
	if tween:
		tween.kill()
	var to := Vector2.ONE * target
	tween = create_tween()
	if Juice.elastic:
		tween.set_trans(Tween.TRANS_ELASTIC)
		tween.set_ease(Tween.EASE_OUT)
		tween.tween_property(self, "scale", to, ELASTIC_TIME)
	else:
		tween.tween_property(self, "scale", to, PLAIN_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Step three: shrink quickly while the button is held down.
func _press() -> void:
	clicked.emit(self)
	if Juice.sound:
		_play(click_player)
	if Juice.grow and look != null:
		look.border_color = PRESS_EDGE
	if not Juice.squash:
		return
	if tween:
		tween.kill()
	tween = create_tween()
	tween.tween_property(self, "scale", Vector2.ONE * PRESS_SCALE, PRESS_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Step three: let go and it bounces back past its size, like a real key.
func _release() -> void:
	_apply_look()
	if not Juice.squash:
		return
	if tween:
		tween.kill()
	tween = create_tween()
	tween.tween_property(self, "scale", Vector2.ONE * (HOVER_SCALE if lit else 1.0), BOUNCE_TIME).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Step four: every sound gets its own pitch, so no two sound the same.
func _play(player: AudioStreamPlayer) -> void:
	player.pitch_scale = 1.0 + rng.randf_range(-PITCH_JITTER, PITCH_JITTER)
	player.play()


## Back to a plain button: the demo calls this when a stage starts.
func reset() -> void:
	if tween:
		tween.kill()
	scale = Vector2.ONE
	lit = false
	tick_player.stop()
	click_player.stop()
	_centre_pivot()
	_apply_style()


## The look of the button: one StyleBoxFlat that menu.gd gives it, used for every state so the
## colours follow `lit` and a press, not the engine's own hover and pressed styles.
const IDLE_FILL := Color("#1a2b52e6")
const LIT_FILL := Color("#2f5fb8f2")
const IDLE_EDGE := Color("#8fd3ff")
const LIT_EDGE := Color("#fff1b0")
const PRESS_EDGE := Color("#ffffff")
const LOOK_TIME := 0.14

var look: StyleBoxFlat
var shade := 0.0:
	set(value):
		shade = value
		_apply_look()
var look_tween: Tween


func _apply_look() -> void:
	if look == null:
		return
	look.bg_color = IDLE_FILL.lerp(LIT_FILL, shade)
	look.border_color = IDLE_EDGE.lerp(LIT_EDGE, shade)


func _shade_to(target: float) -> void:
	if look_tween:
		look_tween.kill()
	look_tween = create_tween()
	look_tween.tween_property(self, "shade", target, LOOK_TIME)


func _apply_style() -> void:
	if look_tween:
		look_tween.kill()
	shade = 0.0
