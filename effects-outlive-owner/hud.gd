class_name Hud
extends CanvasLayer
## The little counter that makes step 3 visible: how many effect nodes are living in the level, not on any rocket. In the plain version the rocket
## takes its effects with it, so it reads zero. With step 1 they move to the level and stay, so the count climbs by three for every rocket and never
## comes down. With step 3 each one frees itself when it has finished, and the count falls back to zero. Drawn on the demo's small base canvas so it
## stays big on a phone.

const INK := Color("#10131f")
const ORANGE := Color("#ff9d2e")
const CREAM := Color("#fff2d6")

var count_label := Label.new()
var caption_label := Label.new()
var panel := PanelContainer.new()
var count := 0


func _ready() -> void:
	layer = 5
	var style := StyleBoxFlat.new()
	style.bg_color = Color(INK, 0.82)
	style.border_color = ORANGE
	style.set_border_width_all(2)
	style.set_corner_radius_all(9)
	style.content_margin_left = 9.0
	style.content_margin_right = 9.0
	style.content_margin_top = 3.0
	style.content_margin_bottom = 3.0
	panel.add_theme_stylebox_override(&"panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)
	panel.add_child(row)
	caption_label.text = "EFFECTS IN THE LEVEL"
	caption_label.add_theme_font_size_override(&"font_size", 11)
	caption_label.add_theme_color_override(&"font_color", CREAM)
	caption_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(caption_label)
	count_label.add_theme_font_size_override(&"font_size", 21)
	count_label.add_theme_color_override(&"font_color", ORANGE)
	count_label.custom_minimum_size = Vector2(16.0, 0.0)
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(count_label)
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	add_child(panel)


## Where the counter's centre sits, as a fraction of the window (x, y).
var at := Vector2(0.5, 0.8)


func place(fraction: Vector2, size_factor := 1.0) -> void:
	at = fraction
	panel.scale = Vector2.ONE * size_factor


func _process(_delta: float) -> void:
	var live := 0
	for node in get_tree().get_nodes_in_group(&"firework_effect"):
		if not node.get_parent() is Rocket:
			live += 1
	count = live
	count_label.text = str(live)
	panel.reset_size()
	panel.pivot_offset = panel.size * 0.5
	panel.position = get_viewport().get_visible_rect().size * at - panel.size * 0.5
