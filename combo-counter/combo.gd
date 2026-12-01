class_name Combo
extends Node3D
## The rooftop boxing gym. A plush in gloves throws punches at a sparring partner, and a combo counter beside the
## partner counts every one that lands. Press 0 for the plain counter, then 1 to 4 to add each step of counter.gd on
## top of the one before. Space throws a punch.
##
## This file is the fight: the stances, the camera and the hand-off from a landed punch to the counter. The lesson
## is in counter.gd.

const BOXER_SCENE := preload("res://boxer.tscn")
const PARTNER_SCENE := preload("res://partner.tscn")
const KEY_STAGES := {KEY_0: 0, KEY_1: 1, KEY_2: 2, KEY_3: 3, KEY_4: 4}
const STAGE_NAMES := [
	"the plain counter: a small number that counts hits",
	"step 1: the number's scale and colour and the hit sound's pitch follow the count",
	"step 2: above ten hits the number jitters",
	"step 3: a fuse burns down under it, and every hit tops it up",
	"step 4: when the fuse runs out the number breaks and falls",
]
## Where the fighters stand along X and which way each turns toward the camera, in degrees.
const BOXER_X := -0.64
const PARTNER_X := 0.64
const YAW_DEGREES := 36.0

@export var stage: Counter.Stage = Counter.Stage.BREAK

var scenery := Scenery.new()
var boxer: Boxer
var partner: Partner
var camera := Camera3D.new()
var counter := Counter.new()
var guide := Label.new()
var cam_position := Vector3(0.0, 1.0, 3.9)
var cam_look := Vector3(0.0, 0.8, 0.0)
var ticks := 0


func _ready() -> void:
	add_child(scenery)
	scenery.build()
	boxer = BOXER_SCENE.instantiate()
	partner = PARTNER_SCENE.instantiate()
	add_child(boxer)
	add_child(partner)
	boxer.position = Vector3(BOXER_X, 0.0, 0.0)
	partner.position = Vector3(PARTNER_X, 0.0, 0.0)
	boxer.rotation.y = deg_to_rad(YAW_DEGREES)
	partner.rotation.y = deg_to_rad(-YAW_DEGREES)
	boxer.partner = partner
	partner.attacker = boxer
	boxer.landed.connect(_on_landed)
	add_child(camera)
	camera.fov = 34.0
	camera.current = true
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(counter)
	counter.broke.connect(_on_broke)
	_add_guide(layer)
	var portrait := get_viewport().get_visible_rect().size.aspect() < 1.0
	if portrait:
		camera.keep_aspect = Camera3D.KEEP_WIDTH
		camera.fov = 41.0
		cam_position = Vector3(0.12, 1.0, 3.7)
		cam_look = Vector3(0.12, 0.95, 0.0)
	else:
		camera.fov = 30.0
		cam_position = Vector3(0.75, 1.15, 5.0)
		cam_look = Vector3(0.75, 0.66, 0.0)
	reset()


## Start the fight again at this stage.
func reset() -> void:
	ticks = 0
	counter.stage = stage
	counter.reset()
	boxer.reset()
	partner.reset()
	_place_camera()
	_place_counter()
	guide.text = "Space: punch    0 to 4: add a step    R: reset    H: hide this\nstage %d  ·  %s" % [stage, STAGE_NAMES[stage]]


func _place_camera() -> void:
	camera.global_position = cam_position
	camera.look_at(cam_look, Vector3.UP)


## The number sits beside the partner: above and to the right of it when the frame is tall, and to its right when the
## frame is wide.
func _place_counter() -> void:
	var size := get_viewport().get_visible_rect().size
	counter.place(Vector2(size.x * 0.72, size.y * 0.27) if size.aspect() < 1.0 else Vector2(size.x * 0.79, size.y * 0.42))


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
		boxer.punch()


func _physics_process(delta: float) -> void:
	ticks += 1
	boxer.step(delta)
	partner.step(delta)
	boxer.follow = move_toward(boxer.follow, partner.push * 0.8, delta * 0.5)


## A glove has landed on the partner: the partner flinches and the counter counts it.
func _on_landed(_side: StringName, _point: Vector3) -> void:
	partner.take_hit()
	counter.count_hit()


## The number has broken: the partner gets a breather and the boxer slumps.
func _on_broke(_count: int) -> void:
	partner.breather()
	boxer.deflate()


func _add_guide(layer: CanvasLayer) -> void:
	guide.position = Vector2(8.0, 5.0)
	guide.add_theme_font_size_override(&"font_size", 8)
	guide.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	guide.add_theme_constant_override(&"outline_size", 3)
	layer.add_child(guide)
