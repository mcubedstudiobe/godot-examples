class_name Camp
extends Node3D
## A night forest clearing with a campfire, and a camper warming its paws on a log. A cold traveller waits out in the fog; WASD or the arrow
## keys walk it in and Space sits it down. Press 0 for the plain version, then 1 to 4 to add each layer of campfire.gd on top of the one before.
##
## This file is the place: the camera, the input, the plushes and their reactions. The lesson is in campfire.gd.

const CAMPER_SCENE := preload("res://camper.tscn")
const KEY_STAGES := {KEY_0: 0, KEY_1: 1, KEY_2: 2, KEY_3: 3, KEY_4: 4}
const STAGE_NAMES := [
	"the plain version: one neutral light, no fog, a steady fire and the same wind everywhere",
	"layer 1: pale blue moonlight, and the fire is the one orange light",
	"layer 2: fog fills the forest, then a negative-density fog volume the size of the firelight clears the camp",
	"layer 3: the fire light's energy wobbles with noise, so the shadows breathe",
	"layer 4: an Area3D crossfades the wind outside into a crackle and a soft melody inside",
]
## The cameras: a low three-quarter view of the fire, the log and the trail out of the fog, one for a tall window (the Short) and one for a
## wide one (X). `fov` is the horizontal field of view when the window is tall and the vertical one when it is wide.
const RIGS := {
	"tall": {"position": Vector3(-0.3, 1.1, 4.0), "look": Vector3(-0.3, -0.2, -0.9), "fov": 38.0, "keep_width": true},
	"wide": {"position": Vector3(-0.3, 1.1, 4.6), "look": Vector3(-0.3, 0.7, -0.6), "fov": 36.0, "keep_width": false},
}

@export var stage := 0

var scenery := Scenery.new()
var lesson := Campfire.new()
var camper: Camper
var traveller := Traveller.new()
var camera := Camera3D.new()
var environment := Environment.new()
var guide := Label.new()
var cam_position := Vector3.ZERO
var cam_look := Vector3.ZERO
var rig := "tall"


func _ready() -> void:
	# After the plushes and the lesson have taken their steps in a tick, so the camera reads what they just did.
	process_priority = 10
	add_child(scenery)
	scenery.build()
	camper = CAMPER_SCENE.instantiate()
	camper.position = Scenery.seat_position(Scenery.SEAT_CAMPER)
	camper.rotation.y = Scenery.seat_yaw(Scenery.SEAT_CAMPER)
	add_child(camper)
	_environment()
	lesson.environment = environment
	lesson.scenery = scenery
	lesson.stage = stage
	add_child(lesson)
	traveller.position = Scenery.TRAVELLER_START
	add_child(traveller)
	add_child(camera)
	camera.current = true
	var size := get_viewport().get_visible_rect().size
	rig = "wide" if size.x >= size.y else "tall"
	var set: Dictionary = RIGS[rig]
	cam_position = set["position"]
	cam_look = set["look"]
	camera.fov = set["fov"]
	camera.keep_aspect = Camera3D.KEEP_WIDTH if set["keep_width"] else Camera3D.KEEP_HEIGHT
	_guide()
	reset()
	apply_camera()


func _environment() -> void:
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.0
	environment.glow_enabled = true
	environment.glow_intensity = 0.5
	environment.glow_bloom = 0.03
	environment.glow_hdr_threshold = 1.0
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.05
	environment.adjustment_saturation = 1.06
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func apply_camera() -> void:
	camera.global_position = cam_position
	camera.look_at(cam_look, Vector3.UP)


func _guide() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	guide.position = Vector2(12.0, 8.0)
	guide.add_theme_font_size_override(&"font_size", 9)
	guide.add_theme_color_override(&"font_outline_color", Color.BLACK)
	guide.add_theme_constant_override(&"outline_size", 4)
	layer.add_child(guide)


## Start again at this stage: the traveller back out in the fog, the camper settled, every layer where the stage puts it.
func reset() -> void:
	lesson.stage = stage
	lesson.reset()
	traveller.reset()
	camper.reset_pose()
	_guide_text()


func _guide_text() -> void:
	guide.text = "WASD / arrows: walk the traveller in    Space: sit by the fire    0 to 4: the plain version, then each layer    R: start again    H: hide this\nstage %d  ·  %s" % [stage, STAGE_NAMES[stage]]


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if KEY_STAGES.has(key.keycode):
		stage = KEY_STAGES[key.keycode]
		lesson.stage = stage
		_guide_text()
	elif key.keycode == KEY_R:
		reset()
	elif key.keycode == KEY_H:
		guide.visible = not guide.visible


func _physics_process(delta: float) -> void:
	var visitor := camper.to_local(traveller.global_position)
	camper.step(delta, visitor, 1.0 if lesson.inside else 0.0)
