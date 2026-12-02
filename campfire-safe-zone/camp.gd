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
## The cameras. A "wide" shot stands inside the clear air, low and just in from its edge, and looks across the fire to the forest, so the camp is crisp and the fog wall starts behind it; a "tight"
## shot comes in on the two plushes at the fire. Each has a set-up for a tall window (the Short) and one for a wide window (X); `fov` is the
## horizontal field of view when the window is tall and the vertical one when it is wide. C swaps the shot.
const RIGS := {
	"tall_wide": {"position": Vector3(0.45, 1.25, 4.3), "look": Vector3(-0.35, 0.75, -1.0), "fov": 38.0, "keep_width": true},
	"tall_tight": {"position": Vector3(-0.6, 1.2, 3.3), "look": Vector3(-0.7, 0.4, -0.3), "fov": 39.0, "keep_width": true},
	"wide_wide": {"position": Vector3(0.45, 1.3, 4.3), "look": Vector3(-0.6, 0.8, -1.2), "fov": 42.0, "keep_width": false},
	"wide_tight": {"position": Vector3(-0.5, 1.25, 4.4), "look": Vector3(-0.65, 0.45, -0.3), "fov": 30.0, "keep_width": false},
}
## How fast the camera glides from one shot to the other, per second.
const GLIDE := 4.0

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
var shot := "wide"
var glide_to := Vector3.ZERO
var look_to := Vector3.ZERO
var fov_to := 40.0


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
	camera.keep_aspect = Camera3D.KEEP_WIDTH if RIGS[rig + "_wide"]["keep_width"] else Camera3D.KEEP_HEIGHT
	_guide()
	reset()
	set_shot(shot, true)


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


## Pick the "wide" or the "tight" shot. The camera glides to it, or jumps there when `snap` is set.
func set_shot(name: String, snap := false) -> void:
	shot = name
	var set: Dictionary = RIGS[rig + "_" + shot]
	glide_to = set["position"]
	look_to = set["look"]
	fov_to = set["fov"]
	if snap:
		cam_position = glide_to
		cam_look = look_to
		camera.fov = fov_to
	apply_camera()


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
	guide.text = "WASD / arrows: walk the traveller in    Space: sit by the fire    C: change the shot    0 to 4: the plain version, then each layer    R: start again    H: hide this\nstage %d  ·  %s" % [stage, STAGE_NAMES[stage]]


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if KEY_STAGES.has(key.keycode):
		stage = KEY_STAGES[key.keycode]
		lesson.stage = stage
		_guide_text()
	elif key.keycode == KEY_C:
		set_shot("tight" if shot == "wide" else "wide")
	elif key.keycode == KEY_R:
		reset()
	elif key.keycode == KEY_H:
		guide.visible = not guide.visible


func _physics_process(delta: float) -> void:
	var visitor := camper.to_local(traveller.global_position)
	camper.step(delta, visitor, 1.0 if lesson.inside else 0.0)
	var k := 1.0 - exp(-GLIDE * delta)
	cam_position = cam_position.lerp(glide_to, k)
	cam_look = cam_look.lerp(look_to, k)
	camera.fov = lerpf(camera.fov, fov_to, k)
	apply_camera()
