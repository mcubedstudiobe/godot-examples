class_name Hud
extends Control
## The catch chance, printed on screen so the odds are plainly the same in every version, and the result when it comes. The chance
## is a small panel with a bar; step one also drops a pin on the bar where the roll landed, and the result is a pill that pops in
## on the frame the capsule gives it. Drawn on the demo's small base canvas, so a pixel here is a big, crisp one on screen.

const FONT := preload("res://fonts/LilitaOne-Regular.ttf")
const PANEL := Vector2(124.0, 34.0)
const PILL := Vector2(66.0, 17.0)
const CAUGHT_COLOUR := Color("#3fd47f")
const ESCAPED_COLOUR := Color("#ff6a5c")
const POP_SECONDS := 0.28

var chance := 0.5
## Where the roll landed, 0 to 1, or -1 for no pin.
var roll := -1.0
## 0 for no result yet, 1 for a catch and 2 for an escape; `age` is how long the pill has been up.
var result := 0
var age := 0.0
var anchor := Vector2(0.97, 0.2)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS


func reset() -> void:
	roll = -1.0
	result = 0
	age = 0.0
	queue_redraw()


func show_result(caught: bool) -> void:
	result = 1 if caught else 2
	age = 0.0
	queue_redraw()


func step(delta: float) -> void:
	age += delta
	if result != 0 and age < POP_SECONDS + 0.1:
		queue_redraw()


## Where the panel sits: its right edge and top are `anchor` of the screen.
func _origin() -> Vector2:
	var size := get_viewport_rect().size
	return Vector2(size.x * anchor.x - PANEL.x, size.y * anchor.y)


func _draw() -> void:
	var at := _origin()
	_round(Rect2(at, PANEL), Color(0.04, 0.07, 0.12, 0.62), 5.0)
	draw_string(FONT, at + Vector2(7.0, 12.0), "CATCH CHANCE", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#ffd24d"))
	draw_string(FONT, at + Vector2(PANEL.x - 7.0 - 34.0, 13.0), "%d%%" % roundi(chance * 100.0), HORIZONTAL_ALIGNMENT_RIGHT, 34.0, 12, Color.WHITE)
	var bar := Rect2(at + Vector2(7.0, 20.0), Vector2(PANEL.x - 14.0, 6.0))
	_round(bar, Color(1.0, 1.0, 1.0, 0.22), 3.0)
	_round(Rect2(bar.position, Vector2(bar.size.x * chance, bar.size.y)), CAUGHT_COLOUR, 3.0)
	draw_rect(Rect2(bar.position + Vector2(bar.size.x * chance - 0.5, -2.0), Vector2(1.0, bar.size.y + 4.0)), Color.WHITE)
	if roll >= 0.0:
		var x := bar.position.x + bar.size.x * roll
		var pin := CAUGHT_COLOUR if roll < chance else ESCAPED_COLOUR
		draw_colored_polygon(PackedVector2Array([Vector2(x - 3.5, bar.position.y - 4.0), Vector2(x + 3.5, bar.position.y - 4.0), Vector2(x, bar.position.y + 1.0)]), Color.WHITE)
		draw_circle(Vector2(x, bar.position.y + bar.size.y * 0.5), 3.4, Color.WHITE)
		draw_circle(Vector2(x, bar.position.y + bar.size.y * 0.5), 2.2, pin)
		draw_string(FONT, at + Vector2(PANEL.x * 0.5 - 40.0, 33.0 + 11.0), "ROLL %.2f" % roll, HORIZONTAL_ALIGNMENT_CENTER, 80.0, 9, Color.WHITE)
	if result != 0:
		var grow := clampf(age / POP_SECONDS, 0.0, 1.0)
		var s := 0.55 + 0.45 * grow + 0.12 * sin(grow * PI)
		var size := PILL * s
		var top_left := Vector2(at.x + PANEL.x - size.x, at.y + PANEL.y + 4.0 + (11.0 if roll >= 0.0 else 0.0))
		var colour := CAUGHT_COLOUR if result == 1 else ESCAPED_COLOUR
		_round(Rect2(top_left, size), colour, size.y * 0.5)
		draw_string(FONT, top_left + Vector2(0.0, size.y * 0.5 + 4.0 * s), "CAUGHT!" if result == 1 else "ESCAPED", HORIZONTAL_ALIGNMENT_CENTER, size.x, int(11 * s), Color("#10261a") if result == 1 else Color("#3a0d08"))


func _round(rect: Rect2, colour: Color, radius: float) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = colour
	style.set_corner_radius_all(int(radius))
	style.anti_aliasing = true
	draw_style_box(style, rect)
