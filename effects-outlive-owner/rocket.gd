class_name Rocket
extends Node3D
## One firework rocket: a cardboard body that flies to a point in the sky and explodes, with three effects as its children:
## a looping spark trail, a one-shot burst and the bang. This file is the whole lesson.
##
## The plain version frees the rocket the moment it explodes. A freed node takes its children with it, so the burst is cut down
## after a quarter of a second and the bang is cut off in mid-sound. Three steps, switched on by the stage, fix that:
##   1  reparent the three effects to the level before the rocket goes (`reparent()` keeps their global transforms);
##   2  stop the trail with `emitting = false`, so no new sparks start while the ones in flight finish;
##   3  free each effect when it is done: the burst on `finished`, the bang on `finished`, the trail after one particle lifetime.

## Seconds from the lit fuse to the explosion: the rocket's flight.
const FUSE_TIME := 1.25
## How long one spark of the trail lives, and how long one star of the burst lives (seconds).
const TRAIL_LIFETIME := 0.8
const BURST_LIFETIME := 1.7
## How long the spent rocket stays in the level after it explodes, before it is freed (seconds).
const LINGER_TIME := 0.25

## Emitted at the moment of the explosion, with the rocket's position.
signal exploded(at: Vector3)

## The three steps. The stage switches them on one at a time.
var step_reparent := false
var step_stop_trail := false
var step_clean_up := false
## The node the effects are handed to: the level.
var level: Node
## Where the rocket flies, in the level's space, and the colours of its burst (an index into `Effects.PALETTES`).
var target := Vector3.ZERO
var palette := 0
var seed_base := 0

var trail: GPUParticles3D
var burst: GPUParticles3D
var bang: AudioStreamPlayer3D
var body := Node3D.new()
var start_at := Vector3.ZERO
var age := 0.0
var flying := false


func _ready() -> void:
	trail = Effects.make_trail(TRAIL_LIFETIME, seed_base + 1)
	burst = Effects.make_burst(BURST_LIFETIME, palette, seed_base + 2)
	bang = Effects.make_bang()
	for effect: Node3D in [trail, burst, bang]:
		effect.add_to_group(&"firework_effect")
		add_child(effect)
	add_child(body)
	body.add_child(Effects.make_body(palette))


## Light the fuse: the rocket lifts off and flies for FUSE_TIME.
func ignite() -> void:
	add_to_group(&"rocket")
	start_at = global_position
	flying = true
	age = 0.0
	trail.emitting = true


func _physics_process(delta: float) -> void:
	if not flying:
		return
	age += delta
	var u := clampf(age / FUSE_TIME, 0.0, 1.0)
	# A rocket kicks off hard and coasts: fast at first, slowing as the motor burns out.
	var s := 1.0 - pow(1.0 - u, 2.2)
	var line := target - start_at
	var side := line.cross(Vector3.UP).normalized()
	var sway := side * sin(u * TAU * 1.5) * 0.18 * (1.0 - u)
	var here := start_at + line * s + sway
	var ahead := start_at + line * minf(s + 0.02, 1.0)
	# The body is built along +Y, so turn +Y toward where the rocket is heading.
	var heading := ahead - here
	var turn := basis if heading.length() < 0.0001 else Basis(Quaternion(Vector3.UP, heading.normalized()))
	global_transform = Transform3D(turn, here)
	if age >= FUSE_TIME:
		flying = false
		_detonate()


## Step 0, the plain version: start the burst and the bang, wait a moment, and free the rocket. Its children go with it.
func _detonate() -> void:
	body.visible = false
	burst.restart()
	bang.play()
	exploded.emit(global_position)
	await get_tree().create_timer(LINGER_TIME).timeout
	if step_reparent:
		_hand_over()
	queue_free()


## Steps 1 to 3: send the effects off to live without their rocket.
func _hand_over() -> void:
	# 1. Move each effect to the level. It keeps its global transform, and a sound already playing and particles already flying go on.
	for effect: Node3D in [trail, burst, bang]:
		effect.reparent(level)
	if step_stop_trail:
		# 2. Stop new sparks. The ones already flying finish on their own.
		trail.emitting = false
	if step_clean_up:
		# 3. Free each effect when it has finished. A looping trail never emits `finished`, so it gets a timer of one spark's life.
		burst.finished.connect(burst.queue_free)
		bang.finished.connect(bang.queue_free)
		get_tree().create_timer(trail.lifetime).timeout.connect(trail.queue_free)
