class_name Attic
extends Node3D
## An old attic at night, seen from the player's eyes: a creaky door with a brass knob, a round window with the moon in it, and a small
## storage room behind the door where a plush is having a midnight snack. Press 0 for the plain version, where E swings the door open
## at once, then 1 to 4 to add each step of door.gd on top of the one before. Move the mouse sideways to push the door.
##
## This file is the place: the camera, the lights, the input and the plush's reaction. The lesson is in door.gd.

const SNACKER_SCENE := preload("res://snacker.tscn")
const KEY_STAGES := {KEY_0: 0, KEY_1: 1, KEY_2: 2, KEY_3: 3, KEY_4: 4}
const STAGE_NAMES := [
	"the plain version: E swings the door open at once, and the room behind it is lit",
	"step 1: moving the mouse sideways turns the door on its hinge, as torque",
	"step 2: the far room is lit so faintly that the opening gap shows black first",
	"step 3: the hinge groans, and its volume and pitch follow how fast the door turns",
	"step 4: a low damping, so the door keeps swinging a little after the mouse stops",
]
## The door angle at which the plush notices, in degrees.
const REVEAL_DEGREES := 78.0
## The player's eyes: where they stand, how high, and how far they lean in toward the door as it opens (metres, and the angle by
## which the lean is complete).
const EYE := Vector3(0.0, 1.35, 2.8)
const LEAN_METRES := 1.4
const LEAN_FULL_DEGREES := 70.0
const LEAN_RATE := 4.0
## A slow sway of the head, as a person's, so a held breath is not a still picture.
const SWAY_METRES := 0.012
const SWAY_HZ := 0.23
## The candle: its light at full, and a faint flicker.
const CANDLE_ENERGY := 1.0
const FLAME_ENERGY := 1.4
const FILL_ENERGY := 0.4
const FACE_ENERGY := 0.8
const FLICKER := 0.06
## The cameras: one for a tall window (the Short) and one for a wide one (X). `fov` is the horizontal field of view when the window is
## tall (the camera keeps the width) and the vertical one when it is wide. `look` is where the camera points. As the player leans in,
## the field of view narrows by `narrow` (the player focuses on the gap) and the camera turns by `turn` toward the room, so the plush
## ends near the middle of the frame.
const RIGS := {
	"tall": {"fov": 46.0, "look": Vector3(0.0, 0.95, 0.0), "keep_width": true, "narrow": 0.24, "turn": Vector3(0.22, 0.2, 0.0)},
	"wide": {"fov": 52.0, "look": Vector3(0.0, 1.05, 0.0), "keep_width": false, "narrow": 0.26, "turn": Vector3(0.1, 0.19, 0.0)},
}

@export var stage: Door.Step = Door.Step.MOMENTUM

var scenery := Scenery.new()
var lesson := Door.new()
var snacker: Snacker
var camera := Camera3D.new()
var environment := Environment.new()
var prompt := Label3D.new()
var guide := Label.new()
var lean := 0.0
var revealed := false
var ticks := 0
var grabbed := false
var clock := 0.0
var rig := "tall"
## The camera's settings, copied so a recording can reframe a cut without touching the constants.
var eye := EYE
var rigs := RIGS.duplicate(true)


func _ready() -> void:
	# After the door and the plush have taken their steps in a frame, so the lights and the camera read what they just did.
	process_priority = 10
	add_child(scenery)
	scenery.build()
	lesson.position = Scenery.HINGE_AT
	lesson.step = stage
	add_child(lesson)
	scenery.dress_door(lesson.body)
	snacker = SNACKER_SCENE.instantiate()
	add_child(snacker)
	scenery.put_on_far_layer(snacker)
	snacker.position = Scenery.CRATE_AT + Vector3(0.0, Scenery.CRATE_SIZE.y + 0.03, 0.05)
	_environment()
	add_child(camera)
	camera.current = true
	var size := get_viewport().get_visible_rect().size
	rig = "wide" if size.x >= size.y else "tall"
	var set: Dictionary = rigs[rig]
	camera.keep_aspect = Camera3D.KEEP_WIDTH if set["keep_width"] else Camera3D.KEEP_HEIGHT
	camera.fov = set["fov"]
	_prompt_and_guide()
	grab(true)
	reset()


func _environment() -> void:
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.008, 0.01, 0.018)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.34, 0.44, 0.78)
	environment.ambient_light_energy = 0.06
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.05
	environment.glow_enabled = true
	environment.glow_intensity = 0.55
	environment.glow_bloom = 0.04
	environment.glow_hdr_threshold = 1.1
	environment.ssao_enabled = true
	environment.ssao_radius = 0.9
	environment.ssao_intensity = 1.6
	environment.volumetric_fog_enabled = true
	environment.volumetric_fog_density = 0.01
	environment.volumetric_fog_albedo = Color(0.62, 0.7, 0.9)
	environment.volumetric_fog_anisotropy = 0.55
	environment.volumetric_fog_length = 14.0
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.06
	environment.adjustment_saturation = 1.08
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


## The "press E" prompt hangs by the knob, in the world, and a small guide of keys sits in a corner (hidden by H).
func _prompt_and_guide() -> void:
	prompt.text = "E   OPEN"
	prompt.font_size = 56
	prompt.pixel_size = 0.0016
	prompt.outline_size = 14
	prompt.modulate = Color(1.0, 0.94, 0.8)
	prompt.outline_modulate = Color(0.05, 0.03, 0.02, 0.95)
	prompt.no_depth_test = true
	prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	prompt.position = Vector3(0.18, 1.4, 0.4)
	add_child(prompt)
	var layer := CanvasLayer.new()
	add_child(layer)
	guide.position = Vector2(12.0, 8.0)
	guide.add_theme_font_size_override(&"font_size", 9)
	guide.add_theme_color_override(&"font_outline_color", Color.BLACK)
	guide.add_theme_constant_override(&"outline_size", 4)
	layer.add_child(guide)


## Capture the mouse the way a game does: it stays inside the window, hidden, and every move arrives as a relative motion.
func grab(on: bool) -> void:
	grabbed = on
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE


## Start again at this stage: the door shut, the plush chewing, the player back where they stood.
func reset() -> void:
	ticks = 0
	clock = 0.0
	lean = 0.0
	revealed = false
	lesson.step = stage
	lesson.reset()
	snacker.reset_pose()
	prompt.visible = stage == Door.Step.PLAIN
	guide.text = "Move the mouse sideways to push the door    E: open (plain version)    0 to 4: add a step    R: reset    Esc: free the mouse    H: hide this\nstage %d  ·  %s" % [stage, STAGE_NAMES[stage]]
	_lights(lesson.far_room_light())
	_place_camera(0.0)


func _input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and grabbed:
		# The unscaled motion in pixels, so the push does not depend on the window's size or its stretch.
		lesson.push(motion.screen_relative.x)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		if KEY_STAGES.has(key.keycode):
			stage = KEY_STAGES[key.keycode]
			reset()
			return
		if key.keycode == KEY_R:
			reset()
			return
		if key.keycode == KEY_H:
			guide.visible = not guide.visible
			return
		if key.keycode == KEY_ESCAPE:
			grab(false)
			return
	var click := event as InputEventMouseButton
	if click != null and click.pressed and not grabbed:
		grab(true)
	if event.is_action_pressed(&"open_door"):
		lesson.snap_open()
		prompt.visible = false


func _physics_process(_delta: float) -> void:
	ticks += 1


func _process(delta: float) -> void:
	clock += delta
	var angle := lesson.angle_degrees()
	_lights(lesson.far_room_light())
	# The player leans in toward the door as it opens, smoothly and by the angle alone.
	var want := smoothstep(0.0, LEAN_FULL_DEGREES, angle)
	lean = lerpf(lean, want, 1.0 - exp(-LEAN_RATE * delta))
	_place_camera(lean)
	# The plush notices once the door has opened far enough (the plain version never gives it the chance: nothing scares anyone).
	if not revealed and stage >= Door.Step.HINGE and angle >= REVEAL_DEGREES:
		revealed = true
		snacker.freeze()
	snacker.step(delta)
	if stage == Door.Step.PLAIN and lesson.snapped:
		prompt.visible = false


func _place_camera(amount: float) -> void:
	var set: Dictionary = rigs[rig]
	var sway := Vector3(sin(clock * TAU * SWAY_HZ), sin(clock * TAU * SWAY_HZ * 1.7 + 1.0) * 0.6, 0.0) * SWAY_METRES
	var at := eye + Vector3(0.0, 0.0, -LEAN_METRES * amount) + sway
	camera.global_position = at
	camera.fov = float(set["fov"]) * (1.0 - float(set["narrow"]) * amount)
	camera.look_at(set["look"] + set["turn"] * amount, Vector3.UP)


## The storage room's lights follow the door: faint while it is shut and the lesson says keep it dark, then rising with the angle.
func _lights(level: float) -> void:
	var flicker := 1.0 + FLICKER * sin(clock * 23.0) * sin(clock * 7.3 + 1.0)
	scenery.candle_light.light_energy = CANDLE_ENERGY * level * flicker
	scenery.far_fill.light_energy = FILL_ENERGY * level
	scenery.face_fill.light_energy = FACE_ENERGY * level
	scenery.flame_material.emission_energy_multiplier = lerpf(0.2, FLAME_ENERGY, level) * flicker
	snacker.tint.set_shader_parameter(&"glow_scale", lerpf(0.03, 0.4, level))
