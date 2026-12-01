class_name Hud
extends Control
## The game's own interface, drawn on the project's small base canvas and scaled up, so a UI pixel is a big pixel: a draw meter
## that fills as the string is drawn, with a notch at each quarter and a glow when it is full. It reads the lesson's `draw` and
## nothing else, and it is hidden in the plain version, which has no draw to show.

const FONT := preload("res://fonts/LilitaOne-Regular.ttf")
const BAR_SIZE := Vector2(86.0, 11.0)
const PANEL := Color(0.05, 0.1, 0.14, 0.72)
const EDGE := Color("#ffffff")
const COOL := Color("#43d3b0")
const WARM := Color("#ffcf3f")
const HOT := Color("#ff7a2e")

## The meter's centre, in UI pixels, and the value it shows.
var meter_at := Vector2(135.0, 300.0)
var value := 0.0
var shown := false
var guide := Label.new()
var lesson: Draw


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	guide.position = Vector2(6.0, 4.0)
	guide.add_theme_font_size_override(&"font_size", 8)
	guide.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	guide.add_theme_constant_override(&"outline_size", 3)
	guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(guide)


func _process(_delta: float) -> void:
	value = lesson.draw if lesson != null else 0.0
	queue_redraw()


func _draw() -> void:
	if not shown:
		return
	var origin := meter_at - BAR_SIZE * 0.5
	var panel := StyleBoxFlat.new()
	panel.bg_color = PANEL
	panel.set_corner_radius_all(6)
	panel.border_color = Color(1.0, 1.0, 1.0, 0.9)
	panel.set_border_width_all(1)
	panel.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	panel.shadow_size = 3
	panel.content_margin_left = 3.0
	draw_style_box(panel, Rect2(origin - Vector2(4.0, 4.0), BAR_SIZE + Vector2(8.0, 8.0)))
	var fill := origin
	var width := BAR_SIZE.x * clampf(value, 0.0, 1.0)
	var colour := COOL.lerp(WARM, smoothstep(0.0, 0.7, value)).lerp(HOT, smoothstep(0.7, 1.0, value))
	if width > 0.5:
		var bar := StyleBoxFlat.new()
		bar.bg_color = colour
		bar.set_corner_radius_all(3)
		draw_style_box(bar, Rect2(fill, Vector2(maxf(width, 6.0), BAR_SIZE.y)))
		# A soft lighter band along the top of the fill.
		var sheen := StyleBoxFlat.new()
		sheen.bg_color = Color(1.0, 1.0, 1.0, 0.35)
		sheen.set_corner_radius_all(2)
		draw_style_box(sheen, Rect2(fill + Vector2(1.5, 1.5), Vector2(maxf(width - 3.0, 3.0), 3.0)))
	for q in 3:
		var x := origin.x + BAR_SIZE.x * float(q + 1) / 4.0
		draw_line(Vector2(x, origin.y + 1.0), Vector2(x, origin.y + BAR_SIZE.y - 1.0), Color(0.0, 0.0, 0.0, 0.35), 1.0)
	draw_string_outline(FONT, origin + Vector2(0.0, -7.0), "DRAW", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, 3, Color(0.05, 0.1, 0.14, 0.9))
	draw_string(FONT, origin + Vector2(0.0, -7.0), "DRAW", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, Color.WHITE)
	if value >= 0.999:
		var glow := StyleBoxFlat.new()
		glow.bg_color = Color(1.0, 0.8, 0.3, 0.0)
		glow.set_corner_radius_all(6)
		glow.border_color = Color(1.0, 0.85, 0.4, 0.9)
		glow.set_border_width_all(2)
		draw_style_box(glow, Rect2(origin - Vector2(5.0, 5.0), BAR_SIZE + Vector2(10.0, 10.0)))
