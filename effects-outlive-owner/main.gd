class_name Main
extends Node3D
## A city rooftop on New Year's Eve. A plush in a party hat touches a sparkler to rockets standing in a row of bottles, and a second plush watches,
## puts its paws over its ears before each bang, flinches at it and cheers if it rings out. The camera sits low and looks up past them at the sky. Press Space (or L) to light the next rocket,
## and 0 to 3 to pick how much of rocket.gd is switched on: 0 is the plain version, where the rocket is freed the moment it explodes and takes its
## burst and its bang with it; each of 1 to 3 adds one step on top of the ones before. R starts again at the current stage.
##
## This file is the place: the camera, the sky, the lights, the input and wiring the plushes, the rockets and the scene-tree panel together. The lesson is in rocket.gd.

const KEY_STAGES := {KEY_0: 0, KEY_1: 1, KEY_2: 2, KEY_3: 3}
const STAGE_NAMES := [
	"the plain version: the rocket is freed when it explodes, and its burst and bang go with it",
	"step 1: reparent the trail, the burst and the bang to the level before the rocket goes",
	"step 2: stop the trail emitting, so its sparks finish on their own",
	"step 3: free each effect when it has finished: the burst and the bang on finished, the trail after one spark's life",
]
## The camera, once for a tall window (a phone) and once for a wide one. `fov` is the horizontal field of view when the window is tall and the
## vertical one when it is wide. The camera looks up past the plushes at the sky.
const RIGS := {
	"tall": {"position": Vector3(0.55, 0.4, 3.4), "look": Vector3(0.55, 3.65, -6.0), "fov": 50.0, "keep_width": true},
	"wide": {"position": Vector3(0.55, 0.4, 3.4), "look": Vector3(0.55, 3.8, -6.0), "fov": 50.0, "keep_width": false},
}
## Where the plushes stand, and where the scene-tree panel sits (its top left), as a fraction of each window shape.
const LIGHTER_AT := Vector3(0.4, 0.0, 0.0)
const WATCHER_AT := Vector3(1.32, 0.0, -0.12)
const HUD_AT := {"tall": Vector2(0.69, 0.205), "wide": Vector2(0.82, 0.14)}
## The panel is drawn on the same small base canvas in every window, so a wide window magnifies it more: scale it back.
const HUD_SIZE := {"tall": 1.15, "wide": 0.66}
## Which way each plush turns, in degrees: a three-quarter view toward the row of bottles, both tipped up at the sky.
const LIGHTER_TURN := -24.0
const WATCHER_TURN := -24.0
## How long to wait, in real time, between silencing the sounds and quitting.
const CLOSE_WAIT_MSEC := 300

@export var stage := 0

var rooftop := Rooftop.new()
var launcher := Launcher.new()
var lighter: Lighter
var watcher: Watcher
var hud := Hud.new()
var camera := Camera3D.new()
var environment := Environment.new()
var moon := DirectionalLight3D.new()
var fill := DirectionalLight3D.new()
var guide := Label.new()
var rig := "tall"


func _ready() -> void:
	get_tree().auto_accept_quit = false
	# After the plushes and the rockets have taken their steps in a tick, so anything that reads them sees what they just did.
	process_priority = 10
	add_child(rooftop)
	rooftop.build()
	_environment()
	_lights()
	lighter = preload("res://lighter.tscn").instantiate()
	lighter.position = LIGHTER_AT
	lighter.rotation_degrees.y = LIGHTER_TURN
	add_child(lighter)
	watcher = preload("res://watcher.tscn").instantiate()
	watcher.position = WATCHER_AT
	watcher.rotation_degrees.y = WATCHER_TURN
	add_child(watcher)
	var size := get_viewport().get_visible_rect().size
	rig = "wide" if size.x >= size.y else "tall"
	launcher.level = self
	launcher.lighter = lighter
	launcher.wide = rig == "wide"
	add_child(launcher)
	launcher.build()
	launcher.rocket_lifted.connect(watcher.brace)
	launcher.rocket_exploded.connect(func(_at: Vector3) -> void: watcher.bang())
	add_child(hud)
	add_child(camera)
	camera.current = true
	camera.keep_aspect = Camera3D.KEEP_WIDTH if RIGS[rig]["keep_width"] else Camera3D.KEEP_HEIGHT
	_guide()
	hud.place(HUD_AT[rig], HUD_SIZE[rig])
	reset()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		OS.delay_msec(CLOSE_WAIT_MSEC)
		get_tree().quit()


func _environment() -> void:
	var sky_material := ShaderMaterial.new()
	sky_material.shader = load("res://night.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_material
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#566099")
	environment.ambient_light_energy = 0.7
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 0.95
	environment.glow_enabled = true
	environment.glow_intensity = 0.8
	environment.glow_bloom = 0.05
	environment.glow_hdr_threshold = 1.0
	environment.glow_hdr_scale = 1.6
	environment.fog_enabled = true
	environment.fog_light_color = Color("#2a2f5a")
	environment.fog_density = 0.006
	environment.fog_sky_affect = 0.0
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.06
	environment.adjustment_saturation = 1.1
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _lights() -> void:
	# The moon: cool, from behind and above, so the plushes' outlines stand off the dark and their shadows fall toward the camera.
	moon.basis = Basis.looking_at(-Vector3(-0.45, 0.8, -0.5).normalized())
	moon.light_color = Color("#a9bcff")
	moon.light_energy = 0.75
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 14.0
	add_child(moon)
	# A soft fill from the camera's side, with no shadows, so a face is never in the dark.
	fill.basis = Basis.looking_at(-Vector3(0.1, 0.35, 1.0).normalized())
	fill.light_color = Color("#c9d3ff")
	fill.light_energy = 0.55
	fill.shadow_enabled = false
	add_child(fill)


func _guide() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	guide.position = Vector2(12.0, 8.0)
	guide.add_theme_font_size_override(&"font_size", 9)
	guide.add_theme_color_override(&"font_outline_color", Color.BLACK)
	guide.add_theme_constant_override(&"outline_size", 4)
	layer.add_child(guide)


func apply_camera() -> void:
	var set: Dictionary = RIGS[rig]
	camera.global_position = set["position"]
	camera.look_at(set["look"], Vector3.UP)
	camera.fov = set["fov"]


## Start again at this stage: every effect cleared, the rockets standing in their bottles, the plushes where they began.
func reset() -> void:
	for node in get_tree().get_nodes_in_group(&"firework_effect"):
		if not node.get_parent() is Rocket:
			node.queue_free()
	launcher.stage = stage
	launcher.reset()
	lighter.position = LIGHTER_AT
	lighter.reset_pose()
	watcher.reset_pose()
	apply_camera()
	_guide_text()


func _guide_text() -> void:
	guide.text = "Space or L: light the next rocket    0 to 3: the plain version, then each step    R: start again    H: hide this\nstage %d  ·  %s" % [stage, STAGE_NAMES[stage]]


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if KEY_STAGES.has(key.keycode):
		stage = KEY_STAGES[key.keycode]
		launcher.stage = stage
		_guide_text()
	elif key.keycode == KEY_R:
		reset()
	elif key.keycode == KEY_H:
		guide.visible = not guide.visible
	elif event.is_action_pressed(&"launch"):
		launcher.launch()


func _physics_process(delta: float) -> void:
	lighter.step(delta)
	watcher.hear(_bang_ringing())
	watcher.step(delta)


## Whether any bang is still sounding.
func _bang_ringing() -> bool:
	for node in get_tree().get_nodes_in_group(&"firework_effect"):
		var bang := node as AudioStreamPlayer3D
		if bang != null and bang.playing:
			return true
	return false
