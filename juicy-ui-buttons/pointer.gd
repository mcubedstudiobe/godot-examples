class_name Pointer
extends CanvasLayer
## The cursor the game draws itself (the system one is hidden), a small ring where a click lands, and
## a gamepad tag that shows while a pad drives the menu. All of it sits on a layer above the UI.

const CURSOR_SIZE := 78.0
const RIPPLE_TIME := 0.38
const RIPPLE_RADIUS := 64.0
## The gamepad tag is drawn this much larger than its design size, so it reads on a phone.
const TAG_SCALE := 1.45
## The scale graph: how many frames it shows, its vertical range, and where it sits (fractions of the window).
const TRACE_FRAMES := 150
const GRAPH_LOW := 1.06
const GRAPH_HIGH := 1.15
const GRAPH_LOW_SQUASH := 0.86
const GRAPH_HIGH_SQUASH := 1.20
const PORTRAIT_GRAPH := Vector4(0.60, 0.215, 0.96, 0.305)
const LANDSCAPE_GRAPH := Vector4(0.07, 0.145, 0.36, 0.27)
const OUTLINE := Color("#0b1530")
const ARROW := [Vector2(0.0, 0.0), Vector2(0.0, 1.0), Vector2(0.25, 0.78), Vector2(0.42, 1.16),
		Vector2(0.60, 1.08), Vector2(0.44, 0.71), Vector2(0.78, 0.71)]

var menu: Menu
var cursor := Control.new()
var tag := Control.new()
var where := Vector2(-200.0, -200.0)
var ripples: Array = []
var pad_on := false
## The scale graph (key G), and the button it follows.
var show_graph := false
var trace: Array[float] = []
var trace_button: JuicyButton


func _ready() -> void:
	layer = 10
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cursor.set_anchors_preset(Control.PRESET_FULL_RECT)
	cursor.draw.connect(_draw_cursor)
	add_child(cursor)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.set_anchors_preset(Control.PRESET_FULL_RECT)
	tag.draw.connect(_draw_tag)
	tag.visible = false
	add_child(tag)


func attach(to: Menu) -> void:
	menu = to
	menu.gamepad_changed.connect(_on_gamepad_changed)


func _on_gamepad_changed(on: bool) -> void:
	pad_on = on
	cursor.visible = not on
	tag.visible = on
	tag.queue_redraw()


func _input(event: InputEvent) -> void:
	# The cursor follows the mouse events themselves, whatever sent them.
	if event is InputEventMouseMotion:
		where = event.position
		cursor.queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		ripples.append(0.0)
		ripples.append(event.position)
		cursor.queue_redraw()


func _process(delta: float) -> void:
	if show_graph and menu != null:
		for button in menu.buttons:
			if button.lit and button != trace_button:
				trace_button = button
				trace.clear()
		if trace_button != null:
			trace.append(trace_button.scale.x)
			if trace.size() > TRACE_FRAMES:
				trace.pop_front()
		cursor.queue_redraw()
	if ripples.is_empty():
		return
	var kept := []
	for i in range(0, ripples.size(), 2):
		var age: float = ripples[i] + delta
		if age < RIPPLE_TIME:
			kept.append(age)
			kept.append(ripples[i + 1])
	ripples = kept
	cursor.queue_redraw()


func _scale() -> float:
	return minf(cursor.size.x, cursor.size.y) / 1080.0


func _draw_cursor() -> void:
	var u := _scale()
	for i in range(0, ripples.size(), 2):
		var t: float = ripples[i] / RIPPLE_TIME
		var centre: Vector2 = ripples[i + 1]
		cursor.draw_arc(centre, RIPPLE_RADIUS * u * (0.35 + 0.65 * t), 0.0, TAU, 48,
				Color(1.0, 0.95, 0.7, 1.0 - t), 7.0 * u * (1.0 - t) + 1.5, true)
	if show_graph and menu != null:
		_draw_graph(u)
	if pad_on:
		return
	var pts := PackedVector2Array()
	for p: Vector2 in ARROW:
		pts.append(where + p * CURSOR_SIZE * u)
	var shadow := PackedVector2Array()
	for p in pts:
		shadow.append(p + Vector2(4.0, 7.0) * u)
	cursor.draw_colored_polygon(shadow, Color(0.0, 0.0, 0.05, 0.4))
	cursor.draw_colored_polygon(pts, Color.WHITE)
	var outline := pts.duplicate()
	outline.append(pts[0])
	cursor.draw_polyline(outline, OUTLINE, 5.0 * u, true)


## A plain gamepad: a body, a cross, two sticks and two round buttons, and the word GAMEPAD.
func _draw_tag() -> void:
	if menu == null:
		return
	var u := _scale() * TAG_SCALE
	var rect := menu.box.get_global_rect()
	var origin := Vector2(rect.position.x, rect.position.y - 86.0 * u)
	var pill := StyleBoxFlat.new()
	pill.bg_color = Color("#0b1530e0")
	pill.set_corner_radius_all(int(30.0 * u))
	pill.border_color = Color("#8fd3ff")
	pill.set_border_width_all(int(4.0 * u))
	tag.draw_style_box(pill, Rect2(origin, Vector2(300.0, 70.0) * u))
	var c := origin + Vector2(52.0, 35.0) * u
	var body := StyleBoxFlat.new()
	body.bg_color = Color("#dfe9ff")
	body.set_corner_radius_all(int(20.0 * u))
	tag.draw_style_box(body, Rect2(c - Vector2(36.0, 20.0) * u, Vector2(72.0, 40.0) * u))
	tag.draw_circle(c + Vector2(-27.0, 12.0) * u, 14.0 * u, Color("#dfe9ff"))
	tag.draw_circle(c + Vector2(27.0, 12.0) * u, 14.0 * u, Color("#dfe9ff"))
	var dark := Color("#1a2b52")
	tag.draw_rect(Rect2(c + Vector2(-26.0, -3.0) * u, Vector2(14.0, 4.0) * u), dark)
	tag.draw_rect(Rect2(c + Vector2(-21.0, -8.0) * u, Vector2(4.0, 14.0) * u), dark)
	tag.draw_circle(c + Vector2(-8.0, 6.0) * u, 4.5 * u, dark)
	tag.draw_circle(c + Vector2(10.0, 6.0) * u, 4.5 * u, dark)
	tag.draw_circle(c + Vector2(20.0, -3.0) * u, 3.5 * u, Color("#ff7a59"))
	tag.draw_circle(c + Vector2(26.0, 3.0) * u, 3.5 * u, Color("#ffd24a"))
	var font := ThemeDB.fallback_font
	tag.draw_string(font, origin + Vector2(104.0, 46.0) * u, "GAMEPAD", HORIZONTAL_ALIGNMENT_LEFT,
			-1.0, int(32.0 * u), Color.WHITE)


## A small graph of the scale of the button that was lit last, over the last couple of seconds, with
## a dashed line at the size it settles at: the overshoot and the wobble of the tween show on it.
func _draw_graph(u: float) -> void:
	if trace_button == null:
		return
	var size := cursor.size
	var portrait := size.y > size.x
	var area := PORTRAIT_GRAPH if portrait else LANDSCAPE_GRAPH
	var box := Rect2(Vector2(area.x * size.x, area.y * size.y), Vector2((area.z - area.x) * size.x, (area.w - area.y) * size.y))
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("#0b1530d8")
	panel.set_corner_radius_all(int(22.0 * u))
	panel.border_color = Color("#8fd3ff")
	panel.set_border_width_all(maxi(2, int(3.0 * u)))
	cursor.draw_style_box(panel, box)
	var low := GRAPH_LOW if not Juice.squash else GRAPH_LOW_SQUASH
	var high := GRAPH_HIGH if not Juice.squash else GRAPH_HIGH_SQUASH
	var inner := box.grow(-14.0 * u)
	inner.position.y += 22.0 * u
	inner.size.y -= 22.0 * u
	var target_y := inner.position.y + inner.size.y * (1.0 - inverse_lerp(low, high, JuicyButton.HOVER_SCALE))
	cursor.draw_dashed_line(Vector2(inner.position.x, target_y), Vector2(inner.end.x, target_y), Color(1.0, 1.0, 1.0, 0.8), maxf(2.0, 3.0 * u), 12.0 * u)
	var points := PackedVector2Array()
	for i in trace.size():
		var x := inner.position.x + inner.size.x * float(i) / float(TRACE_FRAMES - 1)
		var y := inner.position.y + inner.size.y * (1.0 - clampf(inverse_lerp(low, high, trace[i]), 0.0, 1.0))
		points.append(Vector2(x, y))
	if points.size() > 1:
		cursor.draw_polyline(points, Color("#ffd24a"), maxf(3.0, 5.0 * u), true)
	cursor.draw_string(ThemeDB.fallback_font, box.position + Vector2(16.0, 30.0) * u, "SCALE", HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(24.0 * u), Color.WHITE)
