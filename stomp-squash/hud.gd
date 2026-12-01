class_name Hud
extends Control
## The game's own interface, drawn on the project's small base canvas and scaled up, so a UI pixel is a big pixel: a score
## counter that rolls up to each new total, and a popup number over every stomp. The popups are pinned to the enemy's place in
## the world, rise, and fade; a chain shows how long it is beside its number.

const FONT := preload("res://fonts/LilitaOne-Regular.ttf")

const PLATE_SIZE := Vector2(104.0, 34.0)
const ROLL_SECONDS := 0.4
const POPUP_POP_SECONDS := 0.18
const POPUP_SECONDS := 0.95
const POPUP_RISE := 20.0
const POPUP_FADE_SECONDS := 0.3
const POPUP_FONT := 20
const EDGE_MARGIN := 4.0
## When a newer number appears an older one lifts away and fades over this long, so two numbers never sit on each other.
const SUPERSEDED_SECONDS := 0.2
const SUPERSEDED_LIFT := 16.0
const POPUP_FONT_PER_CHAIN := 3
const POPUP_FONT_MAX := 34
const CREAM := Color("#fff2d0")
const GOLD := Color("#ffd24a")
const PLATE := Color(0.13, 0.07, 0.03, 0.72)
const PLATE_EDGE := Color("#e8a23a")
## Chain colours, from the first stomp to the fifth and beyond.
const CHAIN_COLOURS := [Color("#fff2d0"), Color("#ffe27a"), Color("#ffb347"), Color("#ff8a4a"), Color("#ff6a6a")]

var camera: Camera3D
## Where the counter's plate sits (its top-left corner), in base-canvas pixels.
var plate_at := Vector2(8.0, 96.0)
var plate_scale := 1.0
var total := 0
var shown := 0.0
var roll_rate := 0.0
var popups: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The interface keeps its own time, so a held game does not freeze a number in the middle of its pop.
	process_mode = Node.PROCESS_MODE_ALWAYS


func reset() -> void:
	total = 0
	shown = 0.0
	roll_rate = 0.0
	popups.clear()
	queue_redraw()


## A stomp scored: the total rolls up to its new value, and a number pops over the enemy (`at` is a point in the world).
func score(points: int, chain: int, at: Vector3, side: float) -> void:
	total += points
	roll_rate = maxf(float(total) - shown, 1.0) / ROLL_SECONDS
	for old in popups:
		if not old.has("replaced_at"):
			old["replaced_at"] = old["age"]
	popups.append({"points": points, "chain": chain, "at": at, "age": 0.0, "side": side})


func _process(delta: float) -> void:
	# The frame's real seconds: the engine's scaled delta with Engine.time_scale divided back out.
	var real := RealTime.seconds(delta)
	if shown < float(total):
		shown = minf(shown + roll_rate * real, float(total))
	for popup in popups:
		popup["age"] = float(popup["age"]) + real
	popups = popups.filter(func(p: Dictionary) -> bool: return float(p["age"]) < _life(p))
	queue_redraw()


## How long a number lives: its own time, or less if a newer number replaced it.
func _life(popup: Dictionary) -> float:
	if popup.has("replaced_at"):
		return minf(POPUP_SECONDS, float(popup["replaced_at"]) + SUPERSEDED_SECONDS)
	return POPUP_SECONDS


func _draw() -> void:
	_draw_plate()
	for popup in popups:
		_draw_popup(popup)


func _draw_plate() -> void:
	draw_set_transform(plate_at, 0.0, Vector2.ONE * plate_scale)
	var panel := StyleBoxFlat.new()
	panel.bg_color = PLATE
	panel.set_corner_radius_all(9)
	panel.border_color = PLATE_EDGE
	panel.set_border_width_all(2)
	panel.shadow_color = Color(0.0, 0.0, 0.0, 0.4)
	panel.shadow_size = 3
	draw_style_box(panel, Rect2(Vector2.ZERO, PLATE_SIZE))
	draw_string(FONT, Vector2(9.0, 12.0), "SCORE", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, Color("#e8c98a"))
	var text := _thousands(int(round(shown)))
	draw_string_outline(FONT, Vector2(9.0, 29.0), text, HORIZONTAL_ALIGNMENT_LEFT, PLATE_SIZE.x - 14.0, 20, 4, Color("#3a1d06"))
	draw_string(FONT, Vector2(9.0, 29.0), text, HORIZONTAL_ALIGNMENT_LEFT, PLATE_SIZE.x - 14.0, 20, GOLD)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_popup(popup: Dictionary) -> void:
	var age: float = popup["age"]
	var chain: int = popup["chain"]
	var size := mini(POPUP_FONT + POPUP_FONT_PER_CHAIN * (chain - 1), POPUP_FONT_MAX)
	var colour: Color = CHAIN_COLOURS[mini(chain - 1, CHAIN_COLOURS.size() - 1)]
	var pop := clampf(age / POPUP_POP_SECONDS, 0.0, 1.0)
	var scale_now := 1.0 + 0.7 * pow(1.0 - pop, 2.0) * (1.0 + 0.5 * sin(pop * PI))
	var rise := POPUP_RISE * ease(clampf(age / POPUP_SECONDS, 0.0, 1.0), 0.45)
	var alpha := clampf((POPUP_SECONDS - age) / POPUP_FADE_SECONDS, 0.0, 1.0)
	if popup.has("replaced_at"):
		var gone := clampf((age - float(popup["replaced_at"])) / SUPERSEDED_SECONDS, 0.0, 1.0)
		alpha = minf(alpha, 1.0 - gone)
		rise += SUPERSEDED_LIFT * gone
	var world: Vector3 = popup["at"] + Vector3(0.85 * float(popup["side"]), 0.2, 0.0)
	var at := camera.unproject_position(world) + Vector2(0.0, -rise)
	var text := "+%s" % _thousands(int(popup["points"]))
	var width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
	# A number never leaves the picture: on a narrow screen the enemy can be near an edge.
	var half := width * 0.5 * scale_now + EDGE_MARGIN
	at.x = clampf(at.x, half, maxf(half, get_viewport_rect().size.x - half))
	draw_set_transform(at, 0.0, Vector2.ONE * scale_now)
	var outline := Color("#3a1d06")
	outline.a = alpha
	colour.a = alpha
	draw_string_outline(FONT, Vector2(-width * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, 5, outline)
	draw_string(FONT, Vector2(-width * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, colour)
	if chain >= 2:
		var tag := "x%d" % chain
		var tag_width := FONT.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13).x
		draw_string_outline(FONT, Vector2(-tag_width * 0.5, -float(size) - 1.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, 4, outline)
		draw_string(FONT, Vector2(-tag_width * 0.5, -float(size) - 1.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, colour)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _thousands(value: int) -> String:
	var s := str(value)
	var out := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			out += ","
		out += s[i]
	return out
