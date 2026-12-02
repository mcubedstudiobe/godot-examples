class_name Main
extends Node3D
## A crumbling cliff path at sunset, and a plush that scrambles along it to the lantern shrine: the checkpoint. Hold W to run, S to duck under the swinging
## log, press Space to hop the dropping log, and press 0 to 4 to pick how much of checkpoint.gd is switched on: 0 is the plain version, where the game saves and
## nothing changes; each of 1 to 4 adds one trick on top of the ones before. R starts again at the current stage.
##
## This file is the place: the camera, the input, and wiring the plush, the hazards and the lesson together. The lesson is in checkpoint.gd.

const KEY_STAGES := {KEY_0: 0, KEY_1: 1, KEY_2: 2, KEY_3: 3, KEY_4: 4}
const STAGE_NAMES := [
	"the plain version: the game saves, and nothing tells the player",
	"trick 1: the action music fades down and a drone is left",
	"trick 2: the lantern bursts alight and stays lit",
	"trick 3: health sweeps to full, with a soft chime",
	"trick 4: a saved icon fades in and lingers",
]
## The cameras. The "wide" shot follows the plush up the path from in front of it and low, at the height of its chest, so the hazards sit behind the plush as it runs at the
## camera and the swinging log, which runs above the height of the lens, passes over the line of sight instead of across it; the "tight" shot is fixed on the landing, where the plush and the shrine share the
## frame with the hazards behind them. The camera cuts to "tight" by itself once the plush is on the landing; C swaps the shot by hand. Each has a set-up for a
## tall window (a phone) and one for a wide window; `fov` is the horizontal field of view when the window is tall and the vertical one when it is wide. A
## "follow" rig is an offset from the plush; the others are fixed points.
const RIGS := {
	"tall_wide": {"follow": true, "offset": Vector3(-1.1, 0.42, 4.2), "look_offset": Vector3(0.0, 0.5, -0.4), "lift": 1.8, "fov": 29.0, "keep_width": true},
	"tall_tight": {"follow": false, "position": Vector3(0.55, 1.0, 2.75), "look": Vector3(0.55, 0.75, -0.2), "fov": 42.0, "keep_width": true},
	"wide_wide": {"follow": true, "offset": Vector3(-1.1, 0.45, 4.6), "look_offset": Vector3(0.0, 0.55, -0.4), "lift": 1.8, "fov": 32.0, "keep_width": false},
	"wide_tight": {"follow": false, "position": Vector3(0.5, 0.95, 3.3), "look": Vector3(0.55, 0.85, -0.3), "fov": 38.0, "keep_width": false},
}
## The camera goes to the "tight" shot when the plush is past this z (the landing begins at its edge), and the farthest forward the following camera goes.
const TIGHT_FROM_Z := -2.2
const FOLLOW_LIMIT_Z := 2.6
## The following camera waits at this z until the plush is within its distance, so that it stays in front of the dropping log's frame and never inside it.
const FOLLOW_FROM_Z := -1.9
## The following camera comes down from its lift between these two z, on the way to the swinging log.
const LIFT_FROM_Z := -6.3
const LIFT_TO_Z := -5.4
## How long to wait, in real time, between silencing the sounds and quitting.
const CLOSE_WAIT_MSEC := 300
## How fast the camera glides from one shot to the other, per second.
const GLIDE := 4.0

@export var stage := 0

var course := Course.new()
var hazards := Hazards.new()
var lesson := Checkpoint.new()
var runner := Runner.new()
var hud := Hud.new()
var camera := Camera3D.new()
var environment := Environment.new()
var sun := DirectionalLight3D.new()
var rim := DirectionalLight3D.new()
var guide := Label.new()
var cam_position := Vector3.ZERO
var cam_look := Vector3.ZERO
var rig := "tall"
var shot := "wide"
var glide_to := Vector3.ZERO
var look_to := Vector3.ZERO
var fov_to := 40.0
var auto_shot := true


func _ready() -> void:
	get_tree().auto_accept_quit = false
	# After the plush, the hazards and the lesson have taken their steps in a tick, so the camera reads what they just did.
	process_priority = 10
	add_child(course)
	course.build()
	_environment()
	_lights()
	add_child(hazards)
	lesson.course = course
	lesson.runner = runner
	lesson.hud = hud
	lesson.stage = stage
	runner.hazards = hazards
	runner.position = Runner.START
	add_child(runner)
	add_child(lesson)
	hud.runner = runner
	add_child(hud)
	lesson.calm_changed.connect(func(v: float) -> void: runner.calm = v)
	add_child(camera)
	camera.current = true
	var size := get_viewport().get_visible_rect().size
	rig = "wide" if size.x >= size.y else "tall"
	camera.keep_aspect = Camera3D.KEEP_WIDTH if RIGS[rig + "_wide"]["keep_width"] else Camera3D.KEEP_HEIGHT
	_guide()
	reset()
	set_shot(shot, true)


## Closing the window: silence the music and wait a moment of real time for the audio thread to free its playbacks, so the exit is clean.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		lesson.silence()
		hazards.thunk.stop()
		OS.delay_msec(CLOSE_WAIT_MSEC)
		get_tree().quit()


func _environment() -> void:
	var sky_material := ShaderMaterial.new()
	sky_material.shader = load("res://sunset.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_material
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#8a7fb8")
	environment.ambient_light_energy = 0.55
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 0.85
	environment.glow_enabled = true
	environment.glow_intensity = 0.55
	environment.glow_bloom = 0.04
	environment.glow_hdr_threshold = 1.0
	environment.fog_enabled = true
	environment.fog_light_color = Color("#eaa58c")
	environment.fog_density = 0.01
	environment.fog_sky_affect = 0.0
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.05
	environment.adjustment_saturation = 1.08
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _lights() -> void:
	# The low sun: warm, from the camera's side, so the plush's face is lit; long soft shadows run away from the camera.
	sun.basis = Basis.looking_at(-Vector3(-0.5, 0.42, 0.75).normalized())
	sun.light_color = Color("#ffb468")
	sun.light_energy = 1.45
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30.0
	add_child(sun)
	# A cool rim from behind the plush, so its outline stands off the sunset.
	rim.basis = Basis.looking_at(-Vector3(0.7, 0.5, -0.6).normalized())
	rim.light_color = Color("#9fa8ff")
	rim.light_energy = 0.55
	add_child(rim)


func apply_camera() -> void:
	camera.global_position = cam_position
	camera.look_at(cam_look, Vector3.UP)


## Pick the "wide" or the "tight" shot. The camera glides to it, or jumps there when `snap` is set.
func set_shot(name: String, snap := false) -> void:
	shot = name
	_aim()
	fov_to = RIGS[rig + "_" + shot]["fov"]
	if snap:
		cam_position = glide_to
		cam_look = look_to
		camera.fov = fov_to
	apply_camera()


## Where the current shot wants the camera and what it looks at, this tick.
func _aim() -> void:
	var set: Dictionary = RIGS[rig + "_" + shot]
	if set["follow"]:
		var at := runner.global_position
		# Up the path the lens rides above the swinging log, so the log never crosses the plush on the way; it comes down to the plush's chest as the plush
		# nears the log, to meet it from below the log's height and see the duck through the gap.
		var lift: float = set.get("lift", 0.0) * (1.0 - smoothstep(LIFT_FROM_Z, LIFT_TO_Z, at.z))
		glide_to = Vector3(at.x, 0.0, clampf(at.z + set["offset"].z, FOLLOW_FROM_Z, FOLLOW_LIMIT_Z)) + Vector3(set["offset"].x, set["offset"].y + lift, 0.0)
		look_to = Vector3(at.x, 0.0, at.z) + set["look_offset"]
	else:
		glide_to = set["position"]
		look_to = set["look"]


func _guide() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	guide.position = Vector2(12.0, 8.0)
	guide.add_theme_font_size_override(&"font_size", 9)
	guide.add_theme_color_override(&"font_outline_color", Color.BLACK)
	guide.add_theme_constant_override(&"outline_size", 4)
	layer.add_child(guide)


## Start again at this stage: the plush back at the start of the path, the hazards at time zero, the checkpoint unlit and unsaved, the music from its first beat.
func reset() -> void:
	auto_shot = true
	lesson.stage = stage
	hazards.reset()
	runner.reset()
	lesson.reset()
	hud.reset()
	course.set_time(0.0)
	_guide_text()


## A respawn: the plush goes back to the start of the path, but the checkpoint stays as the game left it, so a lit lantern stays lit.
func respawn() -> void:
	hazards.reset()
	runner.respawn()
	lesson.respawn()


func _guide_text() -> void:
	guide.text = "W / up: run    S / down: duck    Space: hop    E: sit at the lantern    X: respawn    C: change the shot    0 to 4: the plain version, then each trick    R: start again    H: hide this\nstage %d  ·  %s" % [stage, STAGE_NAMES[stage]]


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if KEY_STAGES.has(key.keycode):
		stage = KEY_STAGES[key.keycode]
		lesson.stage = stage
		_guide_text()
	elif key.keycode == KEY_C:
		auto_shot = false
		set_shot("tight" if shot == "wide" else "wide")
	elif key.keycode == KEY_R:
		reset()
	elif key.keycode == KEY_H:
		guide.visible = not guide.visible
	elif event.is_action_pressed(&"respawn"):
		respawn()


func _physics_process(delta: float) -> void:
	if auto_shot:
		var want := "tight" if runner.global_position.z > TIGHT_FROM_Z else "wide"
		if want != shot:
			shot = want
			fov_to = RIGS[rig + "_" + shot]["fov"]
	_aim()
	var k := 1.0 - exp(-GLIDE * delta)
	cam_position = cam_position.lerp(glide_to, k)
	cam_look = cam_look.lerp(look_to, k)
	camera.fov = lerpf(camera.fov, fov_to, k)
	apply_camera()
	course.set_time(hazards.clock)
