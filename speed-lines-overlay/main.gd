class_name Main
extends Node3D
## A seaside pier at sunset, and a plush on roller skates racing down the boardwalk toward the camera, which keeps up with it so well that the speed disappears. It
## cruises at top speed by itself; hold S to brake. Press 0 to 5 to pick how much of the speed lines is switched on (the steps are listed in speed_lines.gd),
## V to turn off each lane's own dash length, speed and offset, C to swap the camera between the one ahead of the skater and the one behind it, and R to start again.
##
## This file is the place: the camera, the input, and wiring the skater, the pier and the lines together. The lesson is in speed_lines.gd and speed_lines.gdshader.

const KEY_STEPS := {KEY_0: 0, KEY_1: 1, KEY_2: 2, KEY_3: 3, KEY_4: 4, KEY_5: 5}
const STEP_NAMES := [
	"no lines: the skater is flat out and it looks like a stroll",
	"step 1: one rectangle across the whole screen, under the HUD",
	"step 2: the angle round the skater cut into thin lanes",
	"step 3: each lane broken into dashes that slide outward",
	"step 4: a fade toward the middle and a clear disc round the skater",
	"step 5: the lines' strength follows the skater's speed",
]
## The cameras, all on a long lens (a narrow field of view, pulled back to keep the framing), so the pier is compressed and the plain run reads calm. "lead" runs ahead of the skater, low, looking back at it, so the face is on screen and the pier streams toward the lens; "chase" runs behind it. Each has
## a set-up for a tall window (a phone) and for a wide one: `offset` from the skater, `look` above its feet, `fov` (horizontal when the window is tall, vertical when it is
## wide).
const RIGS := {
	"lead_tall": {"offset": Vector3(1.25, 0.5, -4.4), "look": Vector3(0.0, 0.62, 0.0), "fov": 30.0, "keep_width": true},
	"lead_wide": {"offset": Vector3(1.4, 0.5, -4.6), "look": Vector3(0.0, 0.62, 0.0), "fov": 30.0, "keep_width": false},
	"chase_tall": {"offset": Vector3(0.8, 0.55, 4.6), "look": Vector3(0.0, 0.7, -1.0), "fov": 30.0, "keep_width": true},
	"chase_wide": {"offset": Vector3(1.0, 0.55, 5.4), "look": Vector3(0.0, 0.7, -1.0), "fov": 30.0, "keep_width": false},
}
## How long to wait, in real time, between silencing the sounds and quitting.
const CLOSE_WAIT_MSEC := 300

@export var step := 0

var pier := Pier.new()
var skater := Skater.new()
var lines := SpeedLines.new()
var hud := Hud.new()
var camera := Camera3D.new()
var environment := Environment.new()
var sun := DirectionalLight3D.new()
var rim := DirectionalLight3D.new()
var fill := DirectionalLight3D.new()
var guide := Label.new()
var roll := AudioStreamPlayer.new()
var rig := "tall"
var view := "lead"


func _ready() -> void:
	get_tree().auto_accept_quit = false
	# After the skater has moved and the gulls have taken their steps, so the camera and the lines read where it is now.
	process_priority = 10
	add_child(pier)
	pier.build()
	_environment()
	_lights()
	add_child(skater)
	add_child(camera)
	camera.current = true
	lines.camera = camera
	lines.skater = skater
	lines.step_on = step
	add_child(lines)
	hud.skater = skater
	hud.lines = lines
	add_child(hud)
	roll.stream = preload("res://sounds/roll.wav")
	add_child(roll)
	roll.play()
	var size := get_viewport().get_visible_rect().size
	rig = "wide" if size.x >= size.y else "tall"
	camera.keep_aspect = Camera3D.KEEP_WIDTH if RIGS["lead_" + rig]["keep_width"] else Camera3D.KEEP_HEIGHT
	_guide()
	reset()


## Closing the window: silence the sounds and wait a moment of real time for the audio thread to free its playbacks, so the exit is clean.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		silence()
		OS.delay_msec(CLOSE_WAIT_MSEC)
		get_tree().quit()


func silence() -> void:
	roll.stop()
	for s in pier.sections:
		for gull in s.gulls:
			gull.voice.stop()


func _environment() -> void:
	var sky_material := ShaderMaterial.new()
	sky_material.shader = load("res://sunset.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_material
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#9a86b8")
	environment.ambient_light_energy = 0.7
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 0.9
	environment.glow_enabled = true
	environment.glow_intensity = 0.5
	environment.glow_bloom = 0.04
	environment.glow_hdr_threshold = 1.0
	environment.fog_enabled = true
	environment.fog_light_color = Color("#f2a98a")
	environment.fog_density = 0.011
	environment.fog_sky_affect = 0.0
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.05
	environment.adjustment_saturation = 1.1
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _lights() -> void:
	# The low sun: warm, from the camera's side and low, so the skater's face is lit and the long shadows fall away from the lens.
	sun.basis = Basis.looking_at(-Vector3(0.45, 0.4, -0.8).normalized())
	sun.light_color = Color("#ffb06a")
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 28.0
	add_child(sun)
	# A cool rim from behind the skater, so its outline stands off the sunset, and nothing is left in the dark.
	rim.basis = Basis.looking_at(-Vector3(-0.6, 0.5, 0.7).normalized())
	rim.light_color = Color("#9fa8ff")
	rim.light_energy = 0.5
	add_child(rim)
	# A soft fill from the camera, with no shadows, so no stall or lamp post leaves the skater's face in the dark.
	fill.basis = Basis.looking_at(-Vector3(0.3, 0.25, -1.0).normalized())
	fill.light_color = Color("#ffd9c0")
	fill.light_energy = 0.55
	add_child(fill)


func _guide() -> void:
	guide.text = "0-5: lines   V: lane variation   C: camera   R: restart   S: brake\n" + STEP_NAMES[step]
	guide.position = Vector2(8.0, 6.0)
	guide.add_theme_font_size_override(&"font_size", 9)
	guide.add_theme_color_override(&"font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
	guide.add_theme_constant_override(&"shadow_offset_x", 1)
	guide.add_theme_constant_override(&"shadow_offset_y", 1)
	var layer := CanvasLayer.new()
	layer.layer = 8
	layer.add_child(guide)
	add_child(layer)


func reset() -> void:
	skater.reset()
	pier.first = -1000
	for s in pier.sections:
		s.index = -99999
	pier.follow(skater.distance)
	lines.reset()
	apply_camera()


func set_step(n: int) -> void:
	step = n
	lines.set_step(n)
	guide.text = "0-5: lines   V: lane variation   C: camera   R: restart   S: brake\n" + STEP_NAMES[n]


func _unhandled_key_input(event: InputEvent) -> void:
	var e := event as InputEventKey
	if e == null or not e.pressed or e.echo:
		return
	if KEY_STEPS.has(e.physical_keycode):
		set_step(KEY_STEPS[e.physical_keycode])
	elif e.physical_keycode == KEY_V:
		lines.per_lane = not lines.per_lane
	elif e.physical_keycode == KEY_C:
		view = "chase" if view == "lead" else "lead"
		apply_camera()
	elif e.physical_keycode == KEY_R:
		reset()


func apply_camera() -> void:
	var r: Dictionary = RIGS[view + "_" + rig]
	camera.fov = r["fov"]
	camera.global_position = skater.global_position + (r["offset"] as Vector3)
	camera.look_at(skater.global_position + (r["look"] as Vector3), Vector3.UP)


func _process(delta: float) -> void:
	pier.follow(skater.distance)
	pier.update(skater.global_position.z, delta)
	apply_camera()
	var share := clampf(skater.speed / Skater.TOP_SPEED, 0.0, 1.0)
	roll.volume_db = lerpf(-44.0, -16.0, share) if share > 0.01 else -80.0
	roll.pitch_scale = lerpf(0.7, 1.15, share)
	pier.sea.position.x = skater.global_position.x
	pier.sea.position.z = skater.global_position.z
