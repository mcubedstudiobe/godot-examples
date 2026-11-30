class_name Station
extends Node3D
## The demo: a menu over a live 3D station window, with a plush in a space helmet behind it.
##
## Keys: 0 to 5 pick how many of the five steps are on (each adds to the one before), C centres
## the pivot (stage 1 starts with it in the corner), G draws a graph of the lit button's scale, H hides this guide. The buttons do nothing
## but feel good: the lesson is how they respond.

const GUIDE := [
	"0  plain buttons: nothing moves, nothing sounds",
	"1  a plain grow, with the pivot in the corner (C centres it)",
	"2  elastic on hover, pivot in the middle",
	"3  squash on press, bounce on release",
	"4  a quiet tick and click, with a random pitch",
	"5  focus does what hover does (gamepad or arrow keys)",
]

## The camera for each shape of window: position, the point it looks at, and its field of view.
## Tall windows keep the width in frame, wide ones keep the height.
const PORTRAIT_CAMERA := {"position": Vector3(0.0, 0.8, 4.3), "look": Vector3(0.0, 0.03, 0.0), "fov": 44.0}
const LANDSCAPE_CAMERA := {"position": Vector3(-0.9, 1.15, 5.6), "look": Vector3(-0.9, 0.62, 0.0), "fov": 30.0}
## How far (in pixels, per unit of window size) the plush looks while a button is lit.
const LOOK_RANGE := 0.4

@export var stage := 0

var camera := Camera3D.new()
var scenery := Scenery.new()
var astronaut := Astronaut.new()
var menu := Menu.new()
var pointer := Pointer.new()
var guide := Label.new()
var ui := CanvasLayer.new()


func _ready() -> void:
	_add_environment()
	add_child(scenery)
	add_child(astronaut)
	add_child(camera)
	camera.current = true
	_wire_gamepad()
	ui.layer = 1
	add_child(ui)
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(menu)
	pointer.attach(menu)
	add_child(pointer)
	guide.position = Vector2(24.0, 18.0)
	guide.add_theme_font_size_override("font_size", 20)
	guide.add_theme_color_override("font_outline_color", Color.BLACK)
	guide.add_theme_constant_override("outline_size", 6)
	ui.add_child(guide)
	menu.lit_changed.connect(_on_lit_changed)
	menu.clicked.connect(_on_clicked)
	get_viewport().size_changed.connect(_frame)
	_frame()
	set_stage(stage)


func _add_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#6f86c8")
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_strength = 1.0
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.5
	env.ssao_enabled = true
	env.ssao_intensity = 1.6
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.12
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)


## The pad's A button accepts, as it does in most games; the engine's default may not have it.
func _wire_gamepad() -> void:
	for event in InputMap.action_get_events(&"ui_accept"):
		if event is InputEventJoypadButton and event.button_index == JOY_BUTTON_A:
			return
	var accept := InputEventJoypadButton.new()
	accept.button_index = JOY_BUTTON_A
	InputMap.action_add_event(&"ui_accept", accept)


func _frame() -> void:
	var size := get_viewport().get_visible_rect().size
	var portrait := size.y > size.x
	var setup: Dictionary = PORTRAIT_CAMERA if portrait else LANDSCAPE_CAMERA
	camera.keep_aspect = Camera3D.KEEP_WIDTH if portrait else Camera3D.KEEP_HEIGHT
	camera.fov = setup["fov"]
	camera.position = setup["position"]
	camera.look_at(setup["look"], Vector3.UP)


func set_stage(value: int) -> void:
	stage = clampi(value, 0, Juice.STAGE_COUNT - 1)
	menu.apply_stage(stage)
	astronaut.reset()
	guide.text = "stage %d: %s" % [stage, GUIDE[stage]]


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode >= KEY_0 and event.keycode <= KEY_5:
		set_stage(event.keycode - KEY_0)
	elif event.keycode == KEY_C:
		Juice.pivot = not Juice.pivot
		menu.recentre()
	elif event.keycode == KEY_G:
		pointer.show_graph = not pointer.show_graph
		pointer.cursor.queue_redraw()
	elif event.keycode == KEY_H:
		guide.visible = not guide.visible


## Where, in window pixels, the plush's head is.
func head_on_screen() -> Vector2:
	return camera.unproject_position(astronaut.global_position + Vector3(0.0, 0.9, 0.0))


func _on_lit_changed(button: JuicyButton, is_lit: bool) -> void:
	if not Juice.plush:
		return
	var quit := menu.buttons.find(button) == menu.buttons.size() - 1
	if is_lit:
		var size := get_viewport().get_visible_rect().size
		var offset := (menu.centre_of(button) - head_on_screen()) / (LOOK_RANGE * minf(size.x, size.y))
		astronaut.look_toward(offset)
		if quit:
			astronaut.set_sad(true)
	else:
		if quit:
			astronaut.set_sad(false)
		var any_lit := menu.buttons.any(func(b: JuicyButton) -> bool: return b.lit)
		if not any_lit:
			astronaut.look_ahead()


func _on_clicked(button: JuicyButton) -> void:
	if Juice.plush and menu.buttons.find(button) != menu.buttons.size() - 1:
		astronaut.happy()
