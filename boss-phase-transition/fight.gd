class_name Fight
extends Node3D
## The forge arena. A small knight fights a big boss, and at half health the boss changes phase. Press 0 for the plain
## switch, then 1 to 5 to add each step of phase_director.gd on top of the one before.
##
## This file is the fight: the stances, the camera, the keys and the hand-off from a landed cut to the director. The
## lesson is in phase_director.gd.
##
##   A / D  (or the arrows)   step back from the boss / toward it
##   Space                    cut with the sword
##   Shift                    hold the shield up
##   0 to 5                   pick a stage and start the fight again
##   R                        start again at this stage       H  hide or show this guide

const BOSS_SCENE := preload("res://boss.tscn")
const KNIGHT_SCENE := preload("res://knight.tscn")
const KEY_STAGES := {KEY_0: 0, KEY_1: 1, KEY_2: 2, KEY_3: 3, KEY_4: 4, KEY_5: 5}
const STAGE_NAMES := [
	"the plain switch: at half health the boss quietly changes its attacks",
	"step 1: a timeout. The boss cannot be hurt and a shockwave pushes the knight back",
	"step 2: the bar climbs back in a new colour while a tone rises with it",
	"step 3: the camera shakes, the boss flashes and chunks of the floor fly up",
	"step 4: a new tint, more glow, narrowed eyes and a quicker idle loop",
	"step 5: the new phase draws on a fresh list of attacks",
]
## Where the boss stands, the way from it to the knight along the floor, and how far the knight starts from it.
const BOSS_AT := Vector3(2.3, 0.0, -0.8)
const AWAY := Vector3(-0.94, 0.0, 0.34)
const START_DISTANCE := 3.4
## How far each fighter turns from facing the other toward the camera: this share of the way, and at most this many degrees.
const TURN_SHARE := 0.45
const TURN_MOST := 50.0
## The boss turns further toward the camera than the knight does, so both of its eyes read under the helmet.
const BOSS_TURN_SHARE := 0.95
const BOSS_TURN_MOST := 105.0
## How much of the pair's sideways drift the camera follows, and how quickly (per second).
const FOLLOW_SHARE := 1.0
const FOLLOW_RATE := 2.5
## Where on the line from the boss to the knight the camera aims, as a share of the way: nearer the boss, so a knight
## pushed back does not drag the boss out of a narrow frame.
const PAIR_WEIGHT := 0.46

@export var stage: int = 5

var forge := Forge.new()
var boss: Boss
var knight: Knight
var director := PhaseDirector.new()
var bar := BossBar.new()
var camera := Camera3D.new()
var guide := Label.new()
var cam_position := Vector3(0.6, 2.6, 15.0)
var cam_look := Vector3(0.5, 2.05, -0.5)
var bar_centre := Vector2.ZERO
var bar_width := 0.0
var ticks := 0
var follow := 0.0
var pair_centre := Vector3.ZERO


func _ready() -> void:
	add_child(forge)
	forge.build()
	boss = BOSS_SCENE.instantiate()
	knight = KNIGHT_SCENE.instantiate()
	add_child(boss)
	add_child(knight)
	boss.position = BOSS_AT
	knight.away = AWAY
	knight.boss = boss
	add_child(director)
	director.boss = boss
	director.knight = knight
	director.bar = bar
	boss.struck.connect(director.on_boss_struck)
	knight.landed.connect(director.on_knight_cut)
	add_child(camera)
	camera.fov = 28.0
	camera.current = true
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(bar)
	_add_guide(layer)
	director.light = forge.boss_light
	forge.boss_light.position = Vector3(0.0, 0.5, 0.2)
	boss.add_child(forge.boss_light)
	var portrait := get_viewport().get_visible_rect().size.aspect() < 1.0
	if portrait:
		camera.keep_aspect = Camera3D.KEEP_WIDTH
		cam_position = Vector3(10.86, 3.2, 9.2)
		cam_look = Vector3(1.31, 2.0, -0.77)
		camera.fov = 34.0
	reset()


## The direction (yaw about the vertical) of a floor vector, so a plush can face along it.
func _facing(v: Vector3) -> float:
	return atan2(v.x, v.z)


## Start the fight again at this stage.
func reset() -> void:
	ticks = 0
	director.reset(stage)
	knight.distance = START_DISTANCE
	_place_camera()
	_turn_fighters()
	_place_bar()
	guide.text = "A/D: step back or in    Space: cut    Shift: shield    0 to 5: add a step    R: reset    H: hide this\nstage %d  ·  %s" % [stage, STAGE_NAMES[stage]]


func _place_camera() -> void:
	camera.global_position = cam_position
	camera.look_at(cam_look, Vector3.UP)
	follow = 0.0
	pair_centre = BOSS_AT + AWAY * START_DISTANCE * PAIR_WEIGHT


func _pair_centre() -> Vector3:
	return boss.position.lerp(knight.position, PAIR_WEIGHT)


## Each fighter faces the other, turned part of the way toward the camera, so both faces show.
func _turn_fighters() -> void:
	var boss_facing := _facing(AWAY)
	var knight_facing := _facing(-AWAY)
	var turn_boss := _toward_camera(boss_facing, boss.position, BOSS_TURN_SHARE, BOSS_TURN_MOST)
	var turn_knight := _toward_camera(knight_facing, boss.position + AWAY * START_DISTANCE, TURN_SHARE, TURN_MOST)
	boss.home_yaw = boss_facing + turn_boss
	knight.heading_offset = rad_to_deg(turn_knight)


func _toward_camera(facing: float, from: Vector3, share: float, most: float) -> float:
	var to_camera := cam_position - from
	var diff := wrapf(_facing(to_camera) - facing, -PI, PI)
	return clampf(diff * share, -deg_to_rad(most), deg_to_rad(most))


## The bar sits at the top of the frame, below whatever the video lays over it: on a tall screen under the headings,
## on a wide one in the top left, above the knight and clear of the boss's horns.
func _place_bar() -> void:
	var size := get_viewport().get_visible_rect().size
	var portrait := size.aspect() < 1.0
	var centre := bar_centre if bar_centre != Vector2.ZERO else (Vector2(size.x * 0.5, 104.0) if portrait else Vector2(120.0, 62.0))
	var width := bar_width if bar_width > 0.0 else (size.x * 0.56 if portrait else 160.0)
	bar.place(centre, width, PhaseDirector.MAX_HEALTH, PhaseDirector.PHASE_TWO_AT)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or key.echo:
		return
	match key.keycode:
		KEY_A, KEY_LEFT:
			knight.walk_back = key.pressed
		KEY_D, KEY_RIGHT:
			knight.walk_forward = key.pressed
		KEY_SHIFT:
			knight.guarding = key.pressed
		KEY_SPACE:
			if key.pressed:
				knight.swing()
		KEY_R:
			if key.pressed:
				reset()
		KEY_H:
			if key.pressed:
				guide.visible = not guide.visible
		_:
			if key.pressed and KEY_STAGES.has(key.keycode):
				stage = KEY_STAGES[key.keycode]
				reset()


func _physics_process(delta: float) -> void:
	ticks += 1
	knight.step(delta)
	boss.step(delta)
	director.on_boss_action_time()
	director.step(delta)
	# The camera trails the pair sideways, so the knight stays in frame when it is pushed back.
	var right := camera.global_basis.x
	var target := (_pair_centre() - pair_centre).dot(right) * FOLLOW_SHARE
	follow += (target - follow) * minf(delta * FOLLOW_RATE, 1.0)
	camera.global_position = cam_position + right * follow + director.shake_offset


func _add_guide(layer: CanvasLayer) -> void:
	guide.position = Vector2(8.0, 5.0)
	guide.add_theme_font_size_override(&"font_size", 8)
	guide.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	guide.add_theme_constant_override(&"outline_size", 3)
	layer.add_child(guide)
