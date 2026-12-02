class_name Hud
extends CanvasLayer
## The two things the player sees about the save: a health bar and a small saved icon (a lantern with a tick). Both are drawn on the 480 x 270 base
## canvas, so a UI pixel stays big and readable on a phone. The bar shows `runner.health`; the lesson's tween moves that value, so the bar only draws it.
## The icon's alpha is a plain number the lesson's tween moves.

## Where the bar's top-left corner sits, in base-canvas pixels, for a tall window (a phone) and a wide one, and how big the pieces are.
const BAR_AT_TALL := Vector2(12.0, 184.0)
const BAR_AT_WIDE := Vector2(16.0, 60.0)
const BAR_SIZE := Vector2(150.0, 20.0)
const HEART := 22.0
const ICON_GAP := 30.0
const ICON_SCALE := 1.4

var runner: Runner
var canvas := Control.new()
var icon_alpha := 0.0
var icon_tween: Tween
var back := StyleBoxFlat.new()
var fill := StyleBoxFlat.new()
var shine := StyleBoxFlat.new()


func _ready() -> void:
	layer = 5
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.draw.connect(_draw_hud)
	add_child(canvas)
	back.bg_color = Color("#2b1f3a")
	back.border_color = Color("#fff2d0")
	back.set_border_width_all(2)
	back.set_corner_radius_all(8)
	fill.set_corner_radius_all(6)
	shine.bg_color = Color(1.0, 1.0, 1.0, 0.32)
	shine.set_corner_radius_all(3)


func _process(_delta: float) -> void:
	canvas.queue_redraw()


func reset() -> void:
	hide_saved()


## The saved icon fades in, stays put, then fades out.
func show_saved(fade_in: float, hold: float, fade_out: float) -> void:
	hide_saved()
	icon_tween = create_tween()
	icon_tween.tween_property(self, "icon_alpha", 1.0, fade_in)
	icon_tween.tween_interval(hold)
	icon_tween.tween_property(self, "icon_alpha", 0.0, fade_out)


func hide_saved() -> void:
	if icon_tween != null and icon_tween.is_valid():
		icon_tween.kill()
	icon_alpha = 0.0


func _draw_hud() -> void:
	var size := canvas.get_viewport_rect().size
	var at := BAR_AT_TALL if size.y > size.x else BAR_AT_WIDE
	var value := clampf(runner.health, 0.0, 1.0)
	# The heart.
	var hc := at + Vector2(HEART * 0.5, BAR_SIZE.y * 0.5)
	var red := Color("#ff4f64")
	canvas.draw_circle(hc + Vector2(-HEART * 0.22, -HEART * 0.12), HEART * 0.3, Color("#2b1f3a"))
	canvas.draw_circle(hc + Vector2(HEART * 0.22, -HEART * 0.12), HEART * 0.3, Color("#2b1f3a"))
	canvas.draw_colored_polygon(PackedVector2Array([hc + Vector2(-HEART * 0.52, -HEART * 0.02), hc + Vector2(HEART * 0.52, -HEART * 0.02), hc + Vector2(0.0, HEART * 0.55)]), Color("#2b1f3a"))
	canvas.draw_circle(hc + Vector2(-HEART * 0.22, -HEART * 0.12), HEART * 0.24, red)
	canvas.draw_circle(hc + Vector2(HEART * 0.22, -HEART * 0.12), HEART * 0.24, red)
	canvas.draw_colored_polygon(PackedVector2Array([hc + Vector2(-HEART * 0.45, 0.0), hc + Vector2(HEART * 0.45, 0.0), hc + Vector2(0.0, HEART * 0.46)]), red)
	# The bar: a dark tray with a cream rim, and a fill that runs from red to green with how much health is left.
	var tray := Rect2(at + Vector2(HEART + 5.0, 0.0), BAR_SIZE)
	canvas.draw_style_box(back, tray)
	var inner := tray.grow(-3.0)
	var width := maxf(inner.size.x * value, inner.size.y)
	fill.bg_color = Color("#ff5a4a").lerp(Color("#5fe07a"), clampf((value - 0.15) / 0.7, 0.0, 1.0))
	canvas.draw_style_box(fill, Rect2(inner.position, Vector2(width, inner.size.y)))
	canvas.draw_style_box(shine, Rect2(inner.position + Vector2(3.0, 1.5), Vector2(maxf(width - 6.0, 4.0), 2.5)))
	# The saved icon: a lantern with a tick, to the right of the bar.
	if icon_alpha > 0.001:
		canvas.draw_set_transform(Vector2(tray.end.x + ICON_GAP, at.y + BAR_SIZE.y * 0.5), 0.0, Vector2.ONE * ICON_SCALE)
		_draw_saved(Vector2.ZERO, icon_alpha)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A little lantern (gold frame, glowing glass, a ring on top) with a green badge and a white tick at its corner.
func _draw_saved(centre: Vector2, a: float) -> void:
	var ink := Color(0.17, 0.12, 0.23, a)
	var gold := Color(1.0, 0.8, 0.3, a)
	var glass := Color(1.0, 0.93, 0.62, a)
	canvas.draw_arc(centre + Vector2(0.0, -13.0), 4.5, PI, TAU, 14, ink, 2.6, true)
	canvas.draw_rect(Rect2(centre + Vector2(-8.0, -11.0), Vector2(16.0, 4.0)), ink)
	canvas.draw_rect(Rect2(centre + Vector2(-6.5, -9.8), Vector2(13.0, 2.2)), gold)
	canvas.draw_rect(Rect2(centre + Vector2(-8.0, -7.0), Vector2(16.0, 17.0)), ink)
	canvas.draw_rect(Rect2(centre + Vector2(-6.0, -5.2), Vector2(12.0, 13.4)), glass)
	canvas.draw_circle(centre + Vector2(0.0, 2.4), 3.2, Color(1.0, 0.62, 0.2, a))
	canvas.draw_rect(Rect2(centre + Vector2(-8.5, 9.0), Vector2(17.0, 3.6)), ink)
	canvas.draw_rect(Rect2(centre + Vector2(-7.0, 9.5), Vector2(14.0, 1.8)), gold)
	var badge := centre + Vector2(9.5, 9.5)
	canvas.draw_circle(badge, 7.4, ink)
	canvas.draw_circle(badge, 6.0, Color(0.3, 0.82, 0.45, a))
	canvas.draw_polyline(PackedVector2Array([badge + Vector2(-3.0, 0.2), badge + Vector2(-0.8, 2.6), badge + Vector2(3.2, -2.4)]), Color(1.0, 1.0, 1.0, a), 2.0, true)
