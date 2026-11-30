class_name Runner
extends Node3D
## The plush running down the winding path. Once the scale is on it gets greedier with every
## pickup in a streak: bigger eyes that turn gold, a lean into the run, a hop on every coin, a
## little more speed. When it spots the last coin lying off the path, it leaves the path for it.

const PLUSH_SCENE := preload("res://plush.tscn")
const RUN_SPEED := 2.6
const GREED_SPEED_BONUS := 0.22
const LEAN_DEGREES := 15.0
const HOP_HEIGHT := 0.24
const HOP_SECONDS := 0.2
## How fast greed drains between pickups, per second.
const GREED_FALL := 0.12
## The detour: how far ahead it spots the last coin, how far off the path it goes, and how long it takes.
const DETOUR_FROM_STAGE := 3
const DETOUR_SIGHT := 7.0
const DETOUR_ACROSS := 3.2
const DETOUR_SECONDS := 1.5
const RETURN_SECONDS := 2.2
## The model's front faces this many degrees from +Z.
const MODEL_YAW := 0.0

var plush: Plush
var stage := 0
var distance := 0.0
var across := 0.0
var greed := 0.0
var detour := 0.0
var detour_target := 0.0
var yaw := 0.0
var turn_rate := 0.0
var hop_clock := 99.0
var hop_amplitude := 0.0
var speed := RUN_SPEED
var seen_last := false


func _ready() -> void:
	plush = PLUSH_SCENE.instantiate()
	add_child(plush)
	# A warm lantern glow that travels with the plush, so it stays lit as it passes through the shade.
	var lantern := OmniLight3D.new()
	lantern.light_color = Color(1.0, 0.72, 0.45)
	lantern.light_energy = 1.1
	lantern.omni_range = 6.0
	lantern.position = Vector3(0.0, 1.6, 0.8)
	add_child(lantern)


func start(new_stage: int, along: float) -> void:
	stage = new_stage
	distance = along
	across = 0.0
	greed = 0.0
	detour = 0.0
	detour_target = 0.0
	seen_last = false
	hop_clock = 99.0
	var ahead := Trail.heading(distance)
	yaw = atan2(ahead.x, ahead.z)
	_place()
	_pose(0.0)


func step(delta: float) -> void:
	greed = maxf(greed - GREED_FALL * delta, 0.0)
	# The detour: spot the last coin, swing off the path to it, and come back once it is taken.
	if stage >= DETOUR_FROM_STAGE and not seen_last and distance >= Trail.LAST_ALONG - DETOUR_SIGHT:
		seen_last = true
		detour_target = 1.0
		greed = 1.0
	var seconds := DETOUR_SECONDS if detour_target > detour else RETURN_SECONDS
	detour = move_toward(detour, detour_target, delta / seconds)
	var before := across
	across = signf(Trail.LAST_ACROSS) * DETOUR_ACROSS * smoothstep(0.0, 1.0, detour)
	speed = RUN_SPEED * (1.0 + GREED_SPEED_BONUS * greed)
	distance += speed * delta
	var side_speed := (across - before) / delta
	var run := Trail.heading(distance) * speed + Trail.right(distance) * side_speed
	var want_yaw := atan2(run.x, run.z)
	var before_yaw := yaw
	yaw = lerp_angle(yaw, want_yaw, 1.0 - exp(-10.0 * delta))
	turn_rate = wrapf(yaw - before_yaw, -PI, PI) / delta
	_place()
	_pose(delta)


func _place() -> void:
	global_position = Trail.place(distance, across)
	rotation.y = yaw + MODEL_YAW


func _pose(delta: float) -> void:
	hop_clock += delta
	var hop := 0.0
	if hop_clock < HOP_SECONDS:
		hop = hop_amplitude * sin(PI * hop_clock / HOP_SECONDS)
	plush.position.y = hop
	plush.run_at(speed)
	var m := plush.motion
	m.lean = LEAN_DEGREES * greed
	m.wide = greed
	m.greed = smoothstep(0.55, 1.0, greed)
	m.bank = clampf(-turn_rate * 6.0, -14.0, 14.0)


## A pickup was collected: with the scale on, the plush gets greedier and hops.
func on_collected(_pickup: Pickup, step: int) -> void:
	if step < 0:
		return
	var level := float(step + 1) / float(Loot.SCALE_SEMITONES.size())
	greed = maxf(greed, level)
	hop_clock = 0.0
	hop_amplitude = HOP_HEIGHT * (0.35 + 0.65 * level)
	if _pickup.last:
		detour_target = 0.0
