class_name Menu
extends Control
## The menu: three big buttons laid out by anchors and containers, so it sits right on a tall phone
## screen and on a wide one. Each button sits in its own plain Control slot: a container resets the
## scale of the children it arranges, which would undo every grow and squash.

signal lit_changed(button: JuicyButton, is_lit: bool)
signal clicked(button: JuicyButton)
signal gamepad_changed(on: bool)

const LABELS: Array[String] = ["PLAY", "OPTIONS", "QUIT"]
## Sizes are for a 1080 px short side and scale with the window.
const BUTTON_HEIGHT := 112.0
const BUTTON_GAP := 28.0
const FONT_SIZE := 58
const CORNER := 38
const BORDER := 6
const SHADOW_SIZE := 22

## Where the menu sits, as fractions of the window: [left, top, right, bottom].
const PORTRAIT_BOX := Vector4(0.13, 0.47, 0.87, 0.685)
const LANDSCAPE_BOX := Vector4(0.07, 0.30, 0.36, 0.76)

var buttons: Array[JuicyButton] = []
var box := VBoxContainer.new()
var font := FontVariation.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.55
	font.spacing_glyph = 3
	add_child(box)
	for label in LABELS:
		var slot := Control.new()
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(slot)
		var button := JuicyButton.new()
		button.text = label
		button.focus_mode = Control.FOCUS_ALL
		button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		slot.add_child(button)
		_dress(button)
		button.lit_changed.connect(func(b: JuicyButton, on: bool) -> void: lit_changed.emit(b, on))
		button.clicked.connect(func(b: JuicyButton) -> void: clicked.emit(b))
		buttons.append(button)
	resized.connect(_layout)
	_layout()


## Give a button its own rounded, outlined, softly shadowed look. One StyleBoxFlat serves every
## state, so the colours follow JuicyButton's own state and the engine's hover colours never show.
func _dress(button: JuicyButton) -> void:
	var look := StyleBoxFlat.new()
	look.set_corner_radius_all(CORNER)
	look.set_border_width_all(BORDER)
	look.shadow_color = Color(0.0, 0.0, 0.02, 0.5)
	look.shadow_size = SHADOW_SIZE
	look.shadow_offset = Vector2(0.0, 10.0)
	look.anti_aliasing = true
	look.corner_detail = 16
	button.look = look
	button._apply_look()
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		button.add_theme_stylebox_override(state, look)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_font_override("font", font)
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_focus_color", Color.WHITE)
	button.add_theme_color_override("font_outline_color", Color("#0b1530"))
	button.add_theme_constant_override("outline_size", 10)


func unit() -> float:
	return minf(size.x, size.y) / 1080.0


## Portrait puts the menu under the plush, landscape puts it beside the plush.
func _layout() -> void:
	var portrait := size.y > size.x
	var area := PORTRAIT_BOX if portrait else LANDSCAPE_BOX
	box.set_anchors_preset(Control.PRESET_TOP_LEFT)
	box.position = Vector2(area.x * size.x, area.y * size.y)
	box.size = Vector2((area.z - area.x) * size.x, (area.w - area.y) * size.y)
	var u := unit()
	box.add_theme_constant_override("separation", roundi(BUTTON_GAP * u))
	for button in buttons:
		button.get_parent().custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT * u)
		button.add_theme_font_size_override("font_size", roundi(FONT_SIZE * u))
		button.add_theme_constant_override("outline_size", roundi(10.0 * u))


## Is the point (in window pixels) near the middle of a button? Where the plush should look.
func centre_of(button: JuicyButton) -> Vector2:
	return button.get_global_transform() * (button.size / 2.0)


## Start a stage: a plain menu with the stage's steps switched on.
func apply_stage(stage: int) -> void:
	Juice.set_stage(stage)
	# Stage 1 starts with the pivot in the corner (the mistake); C centres it.
	Juice.pivot = stage >= 2
	JuicyButton.gamepad = false
	JuicyButton.reseed()
	get_viewport().gui_release_focus()
	for button in buttons:
		button.reset()
	gamepad_changed.emit(false)


func recentre() -> void:
	for button in buttons:
		button._centre_pivot()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and JuicyButton.gamepad:
		_use_gamepad(false)
	elif _is_pad_event(event) and not JuicyButton.gamepad:
		_use_gamepad(true)
		# The first pad press only wakes the menu: it puts the focus on the first button.
		if get_viewport().gui_get_focus_owner() == null:
			buttons[0].grab_focus()
		get_viewport().set_input_as_handled()


func _is_pad_event(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		return true
	return event is InputEventJoypadMotion and absf(event.axis_value) > 0.5


func _use_gamepad(on: bool) -> void:
	JuicyButton.gamepad = on
	if not on:
		get_viewport().gui_release_focus()
	for button in buttons:
		button._refresh()
	gamepad_changed.emit(on)
