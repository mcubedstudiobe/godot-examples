class_name Hud
extends CanvasLayer
## The game's own interface, drawn on the 480 x 270 base canvas so a UI pixel stays big on a phone: a speed gauge in a corner. It sits on a layer above the speed
## lines, so the lines slide under it.

const GAUGE_AT_TALL := Vector2(12.0, 520.0)
const GAUGE_AT_WIDE := Vector2(12.0, 150.0)
const GAUGE_SIZE := Vector2(118.0, 26.0)
## The gap kept between the gauge and the bottom of the canvas.
const GAUGE_MARGIN := 12.0

var skater: Skater
var lines: SpeedLines
var canvas := Control.new()
var back := StyleBoxFlat.new()
var fill := StyleBoxFlat.new()
var shine := StyleBoxFlat.new()
var shown := true


func _ready() -> void:
	layer = 5
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.draw.connect(_draw_hud)
	add_child(canvas)
	back.bg_color = Color("#241a3a")
	back.border_color = Color("#fff2d0")
	back.set_border_width_all(2)
	back.set_corner_radius_all(7)
	fill.set_corner_radius_all(4)
	shine.bg_color = Color(1.0, 1.0, 1.0, 0.3)
	shine.set_corner_radius_all(2)


func _process(_delta: float) -> void:
	canvas.queue_redraw()


func _draw_hud() -> void:
	if not shown:
		return
	var size := get_viewport().get_visible_rect().size
	var at := GAUGE_AT_TALL if size.y > size.x else GAUGE_AT_WIDE
	# A window that is only a little taller than wide has a short canvas: keep the whole gauge on it.
	at.y = minf(at.y, size.y - GAUGE_SIZE.y - 14.0 - GAUGE_MARGIN)
	var share := clampf(skater.speed / Skater.TOP_SPEED, 0.0, 1.0)
	canvas.draw_style_box(back, Rect2(at, Vector2(GAUGE_SIZE.x, GAUGE_SIZE.y + 14.0)))
	var font := ThemeDB.fallback_font
	canvas.draw_string(font, at + Vector2(7.0, 15.0), "SPEED", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Color("#fff2d0"))
	var number := "%d" % roundi(skater.speed * 3.6)
	canvas.draw_string(font, at + Vector2(GAUGE_SIZE.x - 7.0 - font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14).x, 15.0), number, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, Color("#ffd23f"))
	var bar := Rect2(at + Vector2(7.0, 22.0), Vector2(GAUGE_SIZE.x - 14.0, 12.0))
	canvas.draw_style_box(back, bar)
	if share > 0.02:
		fill.bg_color = Color("#ff6f61").lerp(Color("#ffd23f"), share)
		var filled := Rect2(bar.position + Vector2(2.0, 2.0), Vector2((bar.size.x - 4.0) * share, bar.size.y - 4.0))
		canvas.draw_style_box(fill, filled)
		canvas.draw_style_box(shine, Rect2(filled.position + Vector2(1.0, 1.0), Vector2(filled.size.x - 2.0, 2.0)))
