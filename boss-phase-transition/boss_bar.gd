class_name BossBar
extends Control
## The boss's health bar: a dark frame, a fill that changes colour with the phase, a notch at half, and nothing
## written on it. It is drawn on the project's small base canvas (480 x 270) and scaled up, so every pixel of the frame
## is a big, readable pixel on a phone. The phase director sets `value` and `colour_mix`; the bar only draws them.

const COLOUR_ONE := Color("#f2b632")
const COLOUR_TWO := Color("#e0245e")
const FRAME_COLOUR := Color("#14101a")
const EDGE_COLOUR := Color("#f4e7d0")
const HEIGHT := 11.0
const EDGE_PIXELS := 1.5

var bar := ProgressBar.new()
var fill := StyleBoxFlat.new()
var back := StyleBoxFlat.new()
var shine := ColorRect.new()
var inner_width := 0.0
var notch := ColorRect.new()
var value := 0.0:
	set(v):
		value = v
		bar.value = v
		shine.size.x = inner_width * clampf(v / maxf(bar.max_value, 0.001), 0.0, 1.0)
## 0 is the first phase's colour, 1 the second's.
var colour_mix := 0.0:
	set(v):
		colour_mix = v
		fill.bg_color = COLOUR_ONE.lerp(COLOUR_TWO, v)
		shine.color = Color(1.0, 1.0, 1.0, 0.22 + 0.1 * v)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.bg_color = FRAME_COLOUR
	back.set_corner_radius_all(3)
	back.set_border_width_all(int(EDGE_PIXELS))
	back.border_color = EDGE_COLOUR
	fill.set_corner_radius_all(2)
	fill.set_expand_margin_all(0.0)
	bar.add_theme_stylebox_override(&"background", back)
	bar.add_theme_stylebox_override(&"fill", fill)
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shine)
	notch.color = EDGE_COLOUR
	notch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(notch)
	colour_mix = 0.0


## Put the bar's centre at `centre` (base pixels) and make it `width` wide, with `max_value` as its full scale and
## the notch at `mark`.
func place(centre: Vector2, width: float, max_value: float, mark: float) -> void:
	bar.max_value = max_value
	size = Vector2(width, HEIGHT)
	position = centre - size * 0.5
	bar.position = Vector2.ZERO
	bar.size = size
	var inner := Rect2(Vector2(EDGE_PIXELS, EDGE_PIXELS), size - Vector2.ONE * EDGE_PIXELS * 2.0)
	inner_width = inner.size.x
	shine.position = inner.position
	shine.size = Vector2(inner.size.x * clampf(value / max_value, 0.0, 1.0), inner.size.y * 0.45)
	notch.size = Vector2(1.0, HEIGHT + 4.0)
	notch.position = Vector2(inner.position.x + inner.size.x * mark / max_value - 0.5, -2.0)
