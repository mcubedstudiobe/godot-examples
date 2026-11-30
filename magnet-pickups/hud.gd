class_name Hud
extends CanvasLayer
## The coin counter in a corner of the screen, and the copies of pickups that fly to it.

const FONT := preload("res://fonts/LilitaOne-Regular.ttf")
const PILL_SIZE := Vector2(300.0, 104.0)
const ICON_RADIUS := 38.0
## How the counter puffs up when a pickup lands: how big, how fast it grows, how long it takes to settle.
const PUFF_SCALE := 1.32
const PUFF_UP_SECONDS := 0.07
const PUFF_SETTLE_SECONDS := 0.26

var root := Control.new()
var icon := CoinIcon.new()
var label := Label.new()
var value := 0
var ui_scale := 1.0
var puff_tween: Tween


func _ready() -> void:
	layer = 10
	root.size = PILL_SIZE
	root.pivot_offset = PILL_SIZE / 2.0
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var panel := Panel.new()
	panel.size = PILL_SIZE
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.1, 0.06, 0.2, 0.78)
	box.set_corner_radius_all(52)
	box.set_border_width_all(5)
	box.border_color = Color(1.0, 0.78, 0.24)
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	box.shadow_size = 10
	box.shadow_offset = Vector2(0.0, 5.0)
	panel.add_theme_stylebox_override(&"panel", box)
	root.add_child(panel)
	icon.radius = ICON_RADIUS
	icon.position = Vector2(66.0, PILL_SIZE.y / 2.0)
	root.add_child(icon)
	label.size = Vector2(170.0, PILL_SIZE.y)
	label.position = Vector2(112.0, -2.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override(&"font", FONT)
	label.add_theme_font_size_override(&"font_size", 78)
	label.add_theme_color_override(&"font_color", Color(1.0, 0.97, 0.88))
	label.add_theme_color_override(&"font_outline_color", Color(0.25, 0.1, 0.02))
	label.add_theme_constant_override(&"outline_size", 10)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(label)
	set_value(0)


## Put the counter's centre at a fraction of the screen, and set how big it is drawn.
func place(centre: Vector2, size_scale: float) -> void:
	ui_scale = size_scale
	root.scale = Vector2.ONE * size_scale
	root.position = centre * get_viewport().get_visible_rect().size - PILL_SIZE / 2.0


## Where a flying copy lands: the middle of the counter's coin, in screen pixels.
func landing_point() -> Vector2:
	return root.get_global_transform() * icon.position


func landing_radius() -> float:
	return ICON_RADIUS * ui_scale


func set_value(v: int) -> void:
	value = v
	label.text = str(v)


## The counter swells and settles. Each pickup that lands restarts it, so a streak keeps it bouncing.
func puff() -> void:
	if puff_tween != null:
		puff_tween.kill()
	puff_tween = create_tween()
	puff_tween.tween_property(root, "scale", Vector2.ONE * ui_scale * PUFF_SCALE, PUFF_UP_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	puff_tween.tween_property(root, "scale", Vector2.ONE * ui_scale, PUFF_SETTLE_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func reset() -> void:
	if puff_tween != null:
		puff_tween.kill()
	root.scale = Vector2.ONE * ui_scale
	set_value(0)
	for child in get_children():
		if child is CoinIcon and child != icon:
			child.queue_free()


## A copy of a pickup that flies from `from` (screen pixels, `radius` big) to the counter's coin.
func fly(from: Vector2, radius: float, gem: int, seconds: float, on_land: Callable) -> void:
	var copy := CoinIcon.new()
	copy.gem = gem
	copy.radius = radius
	copy.position = from
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(copy)
	var to := landing_point()
	var control := from.lerp(to, 0.4) + Vector2(0.0, -from.distance_to(to) * 0.22)
	var tween := create_tween()
	tween.tween_method(_fly_step.bind(copy, from, control, to, radius), 0.0, 1.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_land.bind(copy, on_land))


## Along a curve that rises from the pickup's place and drops onto the counter, shrinking to its size.
func _fly_step(t: float, copy: CoinIcon, from: Vector2, control: Vector2, to: Vector2, radius: float) -> void:
	copy.position = from.lerp(control, t).lerp(control.lerp(to, t), t)
	copy.radius = lerpf(radius, landing_radius(), t)


func _land(copy: CoinIcon, on_land: Callable) -> void:
	on_land.call()
	copy.queue_free()
