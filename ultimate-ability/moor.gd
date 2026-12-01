class_name Moor
extends Node3D
## A ruined stone circle on a misty moor at dusk. A plush wizard casts a long-cooldown spell with a big damage number at three
## plush trainees in padded armour. Press 0 for the plain cast, then 1 to 5 to turn on each step of ultimate.gd, each one on
## top of the one before. Space casts.
##
## This file is the moor: the plushes, the camera, the interface and the input. The lesson is in ultimate.gd.

const CASTER_SCENE := preload("res://caster.tscn")
const TRAINEE_SCENE := preload("res://trainee.tscn")
const THUMP := preload("res://sounds/thump.wav")
const KEY_STAGES := {KEY_0: 0, KEY_1: 1, KEY_2: 2, KEY_3: 3, KEY_4: 4, KEY_5: 5}
const STAGE_NAMES := [
	"the plain cast: it fires at once with a small effect, and the trainees barely react",
	"step 1: the caster gathers energy for a second, motes flow in and a tone climbs",
	"step 2: the moor goes dark while the caster keeps its own light",
	"step 3: the last half second of the gather runs slowed, and the caster keeps full speed",
	"step 4: the field of view pushes in through the gather and pulls out wide on release",
	"step 5: a pulse, a wave across every edge, a long tremor, a boom, and the trainees are blown over",
]
const SEED := 20261201

## The cast: where the caster stands and which way its body faces (degrees about the vertical).
const CASTER_AT := Vector3(-1.2, 0.0, 1.2)
const CASTER_YAW := 82.0
## The trainees, nearest the camera first, and the way their bodies face.
const TRAINEE_AT := [Vector3(0.7, 0.0, -0.35), Vector3(1.65, 0.0, 0.35), Vector3(2.6, 0.0, -0.35)]
const TRAINEE_YAW := -62.0
const TRAINEE_SCALE := [1.0, 0.96, 1.04]
const TRAINEE_ARMOUR := [Color("#2e6f78"), Color("#a8742c"), Color("#7b2f4e")]
const TRAINEE_PLUME := [Color("#e0503f"), Color("#3f7fe0"), Color("#5fd16a")]
const THUMP_DB := -8.0
## The two set-ups: a wide one for a landscape screen and a tall one for a portrait screen. Each is a camera (a position, a point
## to look at, a field of view and whether that field of view is kept across the width) and where everyone stands. The tall
## screen has little width, so the trainees stand in a line that runs away from the camera instead of across it.
const RIGS := {
	"wide": {"pos": Vector3(-0.3, 1.55, 6.6), "look": Vector3(0.15, 1.0, 0.0), "fov": 35.0, "keep_width": false, "push_aim": 0.12,
			"caster": CASTER_AT, "caster_yaw": CASTER_YAW, "trainees": TRAINEE_AT, "trainee_yaws": [TRAINEE_YAW, -25.0, TRAINEE_YAW],
			"blows": [Vector3(0.6, 0.0, 0.8), Vector3(0.8, 0.0, 0.6), Vector3(0.6, 0.0, -0.8)], "lying_yaws": [TRAINEE_YAW, -55.0, TRAINEE_YAW]},
	"tall": {"pos": Vector3(0.15, 1.5, 5.8), "look": Vector3(0.45, 0.75, 0.2), "fov": 61.0, "keep_width": true, "push_aim": 0.1,
			"caster": Vector3(-0.9, 0.0, 1.2), "caster_yaw": 115.0,
			"trainees": [Vector3(0.05, 0.0, -0.8), Vector3(1.45, 0.0, 0.8), Vector3(0.8, 0.0, 0.1)], "trainee_yaws": [-15.0, -20.0, -30.0],
			"blows": [Vector3(0.6, 0.0, -0.1), Vector3(0.3, 0.0, 0.1), Vector3(0.5, 0.0, 0.0)], "lying_yaws": [-55.0, -60.0, -60.0]},
}

var scenery := Scenery.new()
var caster: Caster
var trainees: Array[Trainee] = []
var camera := Camera3D.new()
var hud := Hud.new()
var fx := ScreenFx.new()
var ultimate := Ultimate.new()
var charge := Motes.new()
var sparks := Motes.new()
var guide := Label.new()
var thump_players: Array[AudioStreamPlayer] = []
## The camera the next reset uses: a rig, or the capture driver's own values.
var cam_position := Vector3.ZERO
var cam_look := Vector3.ZERO
var cam_fov := 40.0
var cam_keep_width := false
var cam_override := false
## The push is aimed: as the field of view narrows, the camera turns this share of the way from its resting target to the caster,
## so the caster's whole head and the staff's orb stay inside the narrowest frame instead of being cropped by its edge.
var push_aim := 0.0
var stage_caster := CASTER_AT
var stage_caster_yaw := CASTER_YAW
var stage_trainees: Array = TRAINEE_AT
var stage_trainee_yaws: Array = [TRAINEE_YAW, TRAINEE_YAW, TRAINEE_YAW]
var stage_blows: Array = [Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT]
var stage_lying_yaws: Array = [TRAINEE_YAW, TRAINEE_YAW, TRAINEE_YAW]
## The capture driver may place the ability slot itself (UI pixels); (-1, -1) leaves it to `_place_hud`.
var slot_override := Vector2(-1.0, -1.0)
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_child(scenery)
	scenery.build()
	caster = CASTER_SCENE.instantiate()
	add_child(caster)
	for i in TRAINEE_AT.size():
		var trainee: Trainee = TRAINEE_SCENE.instantiate()
		trainee.armour_colour = TRAINEE_ARMOUR[i]
		trainee.plume_colour = TRAINEE_PLUME[i]
		trainee.setup(i, 0.0)
		add_child(trainee)
		trainee.scale_factor = TRAINEE_SCALE[i]
		trainee.add_to_layer(Plush.LAYER_TRAINEE)
		trainees.append(trainee)
		scenery.dimmed.append(trainee.tint)
		trainee.landed.connect(_on_landed.bind(i))
		var player := AudioStreamPlayer.new()
		player.stream = THUMP
		player.volume_db = THUMP_DB
		add_child(player)
		thump_players.append(player)
	charge.mode = Motes.Mode.INWARD
	add_child(charge)
	sparks.mode = Motes.Mode.BURST
	sparks.count = 48
	sparks.mote_size = 0.05
	add_child(sparks)
	add_child(camera)
	camera.current = true
	var attributes := CameraAttributesPractical.new()
	attributes.dof_blur_far_enabled = true
	attributes.dof_blur_far_distance = 9.0
	attributes.dof_blur_far_transition = 7.0
	attributes.dof_blur_amount = 0.06
	camera.attributes = attributes
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	layer.add_child(fx)
	var ui := CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	ui.add_child(hud)
	ui.add_child(guide)
	_add_guide()
	ultimate.moor = self
	ultimate.camera = camera
	ultimate.caster = caster
	ultimate.trainees = trainees
	ultimate.scenery = scenery
	ultimate.hud = hud
	ultimate.fx = fx
	ultimate.charge = charge
	ultimate.sparks = sparks
	add_child(ultimate)
	reset()


## Start the moor again at the current stage: everyone back where they began, the light and the camera at rest.
func reset() -> void:
	rng.seed = SEED
	_pick_camera()
	caster.place_at(stage_caster, stage_caster_yaw)
	for i in trainees.size():
		trainees[i].place(stage_trainees[i], stage_trainee_yaws[i])
	camera.global_position = cam_position
	camera.look_at(cam_look, Vector3.UP)
	camera.fov = cam_fov
	camera.keep_aspect = Camera3D.KEEP_WIDTH if cam_keep_width else Camera3D.KEEP_HEIGHT
	caster.look_toward = _look_at_angle(stage_caster, stage_caster_yaw, _trainee_centre())
	for i in trainees.size():
		trainees[i].look_toward_caster = _look_at_angle(trainees[i].home, stage_trainee_yaws[i], stage_caster + Vector3(0.0, 0.9, 0.0))
	ultimate.reset()
	_place_hud()
	guide.text = "Space: cast    0 to 5: add a step    R: reset    H: hide this\nstage %d  ·  %s" % [ultimate.stage, STAGE_NAMES[ultimate.stage]]


func _pick_camera() -> void:
	var size := get_viewport().get_visible_rect().size
	var rig: Dictionary = RIGS["tall"] if size.y > size.x else RIGS["wide"]
	stage_caster = rig["caster"]
	stage_caster_yaw = rig["caster_yaw"]
	stage_trainees = rig["trainees"]
	stage_trainee_yaws = rig["trainee_yaws"]
	stage_blows = rig["blows"]
	stage_lying_yaws = rig["lying_yaws"]
	push_aim = rig["push_aim"]
	if cam_override:
		return
	cam_position = rig["pos"]
	cam_look = rig["look"]
	cam_fov = rig["fov"]
	cam_keep_width = rig["keep_width"]


func _trainee_centre() -> Vector3:
	var centre := Vector3.ZERO
	for at: Vector3 in stage_trainees:
		centre += at
	return centre / float(trainees.size()) + Vector3(0.0, 0.9, 0.0)


## How far (degrees) a plush must turn its head to face `target`: positive look_yaw turns to the plush's right.
func _look_at_angle(at: Vector3, facing: float, target: Vector3) -> float:
	var local := Transform3D(Basis(Vector3.UP, deg_to_rad(facing)), at).affine_inverse() * target
	return clampf(-rad_to_deg(atan2(local.x, local.z)), -55.0, 55.0)


## Lay the interface out for this screen. On a wide screen the slot sits small in the bottom-left corner, clear of the characters;
## on a tall screen it sits low under the feet, with the middle of the screen left to the show and the top and bottom bands to the
## headings and captions the video puts there.
func _place_hud() -> void:
	var size := get_viewport().get_visible_rect().size
	if size.y > size.x:
		hud.slot_scale = 0.85
		hud.slot_at = Vector2(15.0, size.y * 0.8)
	else:
		hud.slot_scale = 0.5
		hud.slot_at = Vector2(14.0, size.y * 0.675)
	if slot_override.x >= 0.0:
		hud.slot_at = slot_override


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if KEY_STAGES.has(key.keycode):
		ultimate.stage = KEY_STAGES[key.keycode]
		reset()
	elif key.keycode == KEY_R:
		reset()
	elif key.keycode == KEY_H:
		guide.visible = not guide.visible
	elif key.keycode == KEY_SPACE:
		ultimate.cast()


func _process(delta: float) -> void:
	# The lesson first (it sets what everyone should do), then the characters do it. The trainees take the engine's scaled
	# delta, so they slow with the world; the caster divides the scale back out inside its own step.
	# The scale the frame began with: the lesson may change it below, and that applies from the next frame's delta.
	var real := delta / maxf(Engine.time_scale, 0.001)
	ultimate.advance(real)
	caster.step(real)
	for trainee in trainees:
		trainee.step(delta)


func _on_landed(index: int) -> void:
	thump_players[index].pitch_scale = 0.9 + 0.1 * float(index)
	thump_players[index].play()


func _add_guide() -> void:
	guide.position = Vector2(8.0, 5.0)
	guide.add_theme_font_size_override(&"font_size", 8)
	guide.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	guide.add_theme_constant_override(&"outline_size", 3)
