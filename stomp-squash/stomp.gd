class_name Stomp
extends Node
## The lesson. Jumping on an enemy's head, given a moment in five steps. Press 0 for the plain version, then 1 to 5 to turn each
## step on, each one on top of the one before. Every knob is a named constant here and every random number is seeded.
##
##   step 1  ABOVE   a touch only counts as a stomp when the player is moving down and the contact's normal points up;
##                   any other touch hurts the player
##   step 2  SQUASH  the enemy's Visual is scaled wide and short and wobbles; a soft squish plays; it pops back up after a beat
##   step 3  HOLD    everything is held for HIT_STOP_FRAMES frames, so the eye catches the squish
##   step 4  BOUNCE  after the hold the player is thrown upward, higher while jump is held
##   step 5  CHAIN   each stomp before the player touches the ground scores more and plays its note one step higher
##
## The plain version (step 0) lets any touch remove the enemy: it simply disappears.

signal contact(info: Dictionary)
signal scored(points: int, chain: int, at: Vector3)
signal hold_started(frames: int)
signal hold_ended

enum Step { PLAIN, ABOVE, SQUASH, HOLD, BOUNCE, CHAIN }

const SQUISH_SOUND := preload("res://sounds/squish.wav")
const NOTE_SOUND := preload("res://sounds/note.wav")
const HURT_SOUND := preload("res://sounds/hurt.wav")

## Step one: how upright the contact's normal must be. The normal's y is 1 for a landing straight on top and 0 for a touch
## from the side; below this it is not "the top edge".
const STOMP_NORMAL_MIN := 0.7
## Step two: the Visual's scale the instant it is stomped, and the flat shape the wobble settles on. Both are wide and short.
const SQUASH_DEEP := Vector3(2.0, 0.26, 0.9)
const SQUASH_REST := Vector3(1.5, 0.5, 0.9)
const WOBBLE_SECONDS := 0.9
const FLAT_SECONDS := 1.25
## Step three: the game is held for this many frames, at this share of normal speed.
const HIT_STOP_FRAMES := 6
const HIT_STOP_SCALE := 0.03
## Step four: the bounce's speed, and its speed while jump is held. Gravity is Hero.GRAVITY.
const BOUNCE_SPEED := 4.2
const BOUNCE_HELD_SPEED := 5.2
## Step five: the first stomp's score (it doubles with each stomp in a chain) and each stomp's note, in semitones above the first.
const SCORE_BASE := 100
## See settle_steps.
const SETTLE_STEPS := 2
const NOTE_SEMITONES := [0, 2, 4, 5, 7, 9, 11, 12]
const SQUISH_DB := -4.0
const NOTE_DB := -3.0
const HURT_DB := -5.0

@export var step: Step = Step.CHAIN

var hero: Hero
var score := 0
## Stomps since the player last touched the ground.
var chain := 0
## Frames of the hold still to run, and the bounce waiting for the hold to end.
var hold_left := 0
var pending_bounce := 0.0
## Physics steps after a reset during which no touch counts: the bodies were just put back, and the physics engine still reports where
## they were a step ago.
var settle_steps := 0
var squish_player := AudioStreamPlayer.new()
var hurt_player := AudioStreamPlayer.new()
## One player per note of the scale, each at its own pitch, so a note rings on while the next one starts.
var note_players: Array[AudioStreamPlayer] = []


func _ready() -> void:
	squish_player.stream = SQUISH_SOUND
	squish_player.volume_db = SQUISH_DB
	squish_player.max_polyphony = 3
	add_child(squish_player)
	hurt_player.stream = HURT_SOUND
	hurt_player.volume_db = HURT_DB
	add_child(hurt_player)
	for semitones: int in NOTE_SEMITONES:
		var player := AudioStreamPlayer.new()
		player.stream = NOTE_SOUND
		player.volume_db = NOTE_DB
		player.pitch_scale = pow(2.0, semitones / 12.0)
		add_child(player)
		note_players.append(player)


## Start over: no chain, no score, the game running at normal speed.
func reset() -> void:
	score = 0
	chain = 0
	hold_left = 0
	pending_bounce = 0.0
	settle_steps = SETTLE_STEPS
	Engine.time_scale = 1.0
	for player: AudioStreamPlayer in [squish_player, hurt_player] + note_players:
		player.stop()


func _exit_tree() -> void:
	# Never leave the game held behind us.
	Engine.time_scale = 1.0


## The player is standing on the ground (or a leaf): a chain never carries over.
func grounded() -> void:
	chain = 0


## Every touch between the player and an enemy comes here, with the speed the player was falling at (negative: down) and the
## normal of the enemy's surface at the contact (pointing toward the player).
func touched(foe: Foe, normal: Vector3, fall_speed: float) -> void:
	if settle_steps > 0:
		return
	if foe.state != Foe.State.WALK and foe.state != Foe.State.WARY:
		return
	var counts := fall_speed < 0.0 and normal.y > STOMP_NORMAL_MIN
	var info := {"foe": foe.slot, "velocity_y": fall_speed, "normal": normal, "stomp": counts or step == Step.PLAIN, "step": step}
	if step == Step.PLAIN or counts:
		contact.emit(info)
		_stomp(foe)
	elif step >= Step.ABOVE and hero.hurt_left <= 0.0:
		contact.emit(info)
		hero.hurt(signf(hero.position.x - foe.position.x))
		foe.glare_at(hero.position.x)
		if step >= Step.ABOVE:
			hurt_player.play()


func _stomp(foe: Foe) -> void:
	var point := foe.position + Vector3(0.0, Foe.CAPSULE_HEIGHT, 0.0)
	chain += 1
	var points := SCORE_BASE
	if step >= Step.CHAIN:
		points = SCORE_BASE << (chain - 1)
	score += points
	scored.emit(points, chain if step >= Step.CHAIN else 1, point)
	if step >= Step.SQUASH:
		squash(foe)
		squish_player.play()
	else:
		foe.vanish()
	if step >= Step.CHAIN:
		note_players[mini(chain - 1, note_players.size() - 1)].play()
	if step >= Step.BOUNCE:
		pending_bounce = BOUNCE_HELD_SPEED if Input.is_action_pressed(&"jump") else BOUNCE_SPEED
		if step >= Step.HOLD:
			hold(HIT_STOP_FRAMES)
		else:
			release_bounce()
	elif step >= Step.HOLD:
		hold(HIT_STOP_FRAMES)


## Step two: flatten the enemy's Visual by scaling it wide and short, the instant it is stomped, then let an elastic tween
## wobble it onto its flat rest shape. The enemy's collision shape is never touched: it is simply switched off for the stomp.
func squash(foe: Foe) -> void:
	foe.kill_tweens()
	foe.state = Foe.State.SQUASHED
	foe.collision_layer = 0
	foe.visual.scale = SQUASH_DEEP
	var tween := foe.create_tween()
	foe.squash_tween = tween
	tween.tween_property(foe.visual, "scale", SQUASH_REST, WOBBLE_SECONDS).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.tween_interval(FLAT_SECONDS)
	tween.tween_callback(foe.pop_up)


## Step three: hold the game for a few frames. The frames are counted in `_process`, which a paused tree does not run, so a
## pause in the middle of a hold waits for it and never skips it.
func hold(frames: int) -> void:
	hold_left = frames
	Engine.time_scale = HIT_STOP_SCALE
	hold_started.emit(frames)


func _physics_process(_delta: float) -> void:
	settle_steps = maxi(settle_steps - 1, 0)


func _process(_delta: float) -> void:
	if hold_left <= 0:
		return
	hold_left -= 1
	if hold_left == 0:
		Engine.time_scale = 1.0
		hold_ended.emit()
		release_bounce()


## Step four: throw the player upward, higher when jump is held.
func release_bounce() -> void:
	if pending_bounce > 0.0:
		hero.velocity.y = pending_bounce
		pending_bounce = 0.0
