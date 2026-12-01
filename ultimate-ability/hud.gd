class_name Hud
extends Control
## The game's own interface, drawn on the project's small base canvas and scaled up, so a UI pixel is a big pixel: an ability
## slot with a long cooldown sweep, and the big damage number that pops over the trainees when the spell lands. The spell's
## numbers never change between the plain cast and the full one; only how it feels does.

const FONT := preload("res://fonts/LilitaOne-Regular.ttf")

## The spell's damage and its cooldown. They are the same at every stage.
const DAMAGE := 48200
const COOLDOWN_SECONDS := 90.0
const SLOT_SIZE := Vector2(166.0, 58.0)
const ICON_RADIUS := 23.0
const NUMBER_FONT_SIZE := 38
const NUMBER_POP_SECONDS := 0.2
const NUMBER_HOLD_SECONDS := 1.9
const NUMBER_FADE_SECONDS := 0.5
const NUMBER_RISE := 26.0
const GOLD := Color("#ffd24a")
const PANEL := Color(0.07, 0.05, 0.13, 0.82)
const PANEL_EDGE := Color("#7a5ac8")

## Where the slot sits (its top-left corner) and the scale it is drawn at.
var slot_at := Vector2(12.0, 190.0)
var slot_scale := 1.0
## Seconds of cooldown left (zero: ready).
var cooldown_left := 0.0
var number := Label.new()
var number_tween: Tween
## The screen point (UI pixels) the damage number floats up from.
var number_from := Vector2(300.0, 90.0)
var ready_glow := 1.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	number.text = _format(DAMAGE)
	number.add_theme_font_override(&"font", FONT)
	number.add_theme_font_size_override(&"font_size", NUMBER_FONT_SIZE)
	number.add_theme_color_override(&"font_color", GOLD)
	number.add_theme_color_override(&"font_outline_color", Color("#2a0d3a"))
	number.add_theme_constant_override(&"outline_size", 8)
	number.add_theme_color_override(&"font_shadow_color", Color(0.0, 0.0, 0.0, 0.55))
	number.add_theme_constant_override(&"shadow_offset_y", 3)
	number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	number.visible = false
	add_child(number)


static func _format(value: int) -> String:
	var s := str(value)
	return s.substr(0, s.length() - 3) + "," + s.substr(s.length() - 3)


func reset() -> void:
	cooldown_left = 0.0
	ready_glow = 1.0
	if number_tween != null:
		number_tween.kill()
	number.visible = false
	queue_redraw()


## The cast: the cooldown starts from full, and the damage number pops over the trainees.
func cast() -> void:
	cooldown_left = COOLDOWN_SECONDS
	ready_glow = 0.0
	show_damage()


func show_damage() -> void:
	if number_tween != null:
		number_tween.kill()
	number.visible = true
	number.modulate.a = 1.0
	number.reset_size()
	var size := number.get_minimum_size()
	number.pivot_offset = size * 0.5
	number.position = number_from - size * 0.5
	number.scale = Vector2.ONE * 1.7
	# The number lives on the game's clock, so a held game holds it where it is; it pops, hangs a moment, rises and fades.
	number_tween = create_tween()
	number_tween.tween_property(number, "scale", Vector2.ONE, NUMBER_POP_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	number_tween.parallel().tween_property(number, "position:y", number.position.y - NUMBER_RISE, NUMBER_POP_SECONDS + NUMBER_HOLD_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	number_tween.tween_interval(NUMBER_HOLD_SECONDS)
	number_tween.tween_property(number, "modulate:a", 0.0, NUMBER_FADE_SECONDS)
	number_tween.tween_callback(func() -> void: number.visible = false)


func _process(delta: float) -> void:
	if cooldown_left > 0.0:
		cooldown_left = maxf(cooldown_left - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	draw_set_transform(slot_at, 0.0, Vector2.ONE * slot_scale)
	var panel := StyleBoxFlat.new()
	panel.bg_color = PANEL
	panel.set_corner_radius_all(9)
	panel.border_color = PANEL_EDGE.lerp(GOLD, ready_glow)
	panel.set_border_width_all(2)
	panel.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	panel.shadow_size = 4
	draw_style_box(panel, Rect2(Vector2.ZERO, SLOT_SIZE))
	var centre := Vector2(10.0 + ICON_RADIUS + 2.0, SLOT_SIZE.y * 0.5)
	_draw_icon(centre)
	# The cooldown sweep: a dark wedge over the icon that covers what is left of the cooldown, drawn clockwise from the top.
	var left := cooldown_left / COOLDOWN_SECONDS
	if left > 0.0:
		var points := PackedVector2Array([centre])
		var steps := maxi(2, int(ceil(left * 64.0)))
		for i in steps + 1:
			var a := -PI * 0.5 + TAU * (1.0 - left) + TAU * left * float(i) / float(steps)
			points.append(centre + Vector2(cos(a), sin(a)) * (ICON_RADIUS + 1.0))
		draw_colored_polygon(points, Color(0.0, 0.0, 0.05, 0.72))
		draw_string_outline(FONT, centre + Vector2(-17.0, 8.0), str(ceili(cooldown_left)), HORIZONTAL_ALIGNMENT_CENTER, 34.0, 20, 4, Color(0.0, 0.0, 0.0, 0.9))
		draw_string(FONT, centre + Vector2(-17.0, 8.0), str(ceili(cooldown_left)), HORIZONTAL_ALIGNMENT_CENTER, 34.0, 20, Color.WHITE)
	var text_x := centre.x + ICON_RADIUS + 9.0
	draw_string(FONT, Vector2(text_x, 20.0), "ULTIMATE", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, Color("#cdb8ff"))
	draw_string(FONT, Vector2(text_x, 37.0), "%s DAMAGE" % _format(DAMAGE), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, GOLD)
	draw_string(FONT, Vector2(text_x, 52.0), "%d s COOLDOWN" % int(COOLDOWN_SECONDS), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Color("#e6e2f4"))


## The slot's icon: a violet disc with a gold eight-point burst.
func _draw_icon(centre: Vector2) -> void:
	draw_circle(centre, ICON_RADIUS, Color("#3b1d78"))
	draw_circle(centre, ICON_RADIUS - 3.0, Color("#5a30b0"))
	var burst := PackedVector2Array()
	for i in 16:
		var a := TAU * float(i) / 16.0 - PI * 0.5
		var r := 17.0 if i % 2 == 0 else 7.0
		burst.append(centre + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(burst, GOLD)
	draw_circle(centre, 5.0, Color("#fff4c4"))
