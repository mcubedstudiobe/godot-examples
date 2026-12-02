class_name Hud
extends CanvasLayer
## A small scene-tree panel that makes step 3 visible. It lists the rockets and their effects the way the editor's Remote tab would: each rocket with
## its Trail, Burst and Bang under it, and, once an effect has been reparented, that effect listed under the level on its own. A line fades out at the
## moment its node is freed. In the plain version the rocket and its three effects fade out together, mid-sound. With step 1 the effects move up to the
## level and their lines stay for ever; with step 3 each one fades when its own node is freed. Drawn on the demo's small base canvas so it stays big on
## a phone.

const INK := Color("#10131f")
const ORANGE := Color("#ff9d2e")
const CREAM := Color("#fff2d6")
const MUTED := Color("#9aa3c7")
const KINDS := ["Rocket", "Trail", "Burst", "Bang"]
const KIND_COLOURS := {
	"Rocket": Color("#e9ecf5"),
	"Trail": Color("#ffa63c"),
	"Burst": Color("#ff5d7a"),
	"Bang": Color("#5ec8ff"),
}
## Seconds a line takes to fade once its node is gone.
const FADE_SECONDS := 0.55
const ROW := 16.0
const FONT_SIZE := 11
const PAD := 7.0
const INDENT := 12.0
const WIDTH := 118.0

var board := Control.new()
## Rockets that have been lit are listed, with their effects; one still standing in its bottle is not. One entry per node ever listed, by instance id: its kind, its rocket's number, whether it is still under that rocket, and how long it has been gone.
var entries := {}
## How many effect nodes are living in the level, not on any rocket.
var count := 0
## Where the panel's top left sits, as a fraction of the window, and its size factor.
var at := Vector2(0.04, 0.2)
var panel_scale := 1.0


func _ready() -> void:
	layer = 5
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.draw.connect(_draw_board)
	add_child(board)


func place(fraction: Vector2, size_factor := 1.0) -> void:
	at = fraction
	panel_scale = size_factor


func _kind_of(node: Node) -> String:
	if node is Rocket:
		return "Rocket"
	if node is AudioStreamPlayer3D:
		return "Bang"
	return "Burst" if (node as GPUParticles3D).one_shot else "Trail"


func _process(delta: float) -> void:
	var live := {}
	var level_effects := 0
	for node in get_tree().get_nodes_in_group(&"rocket"):
		var id := node.get_instance_id()
		live[id] = true
		if not entries.has(id):
			entries[id] = {"kind": "Rocket", "index": String(node.name).trim_prefix("Rocket").to_int(), "under": false, "gone": -1.0}
	for node in get_tree().get_nodes_in_group(&"firework_effect"):
		var id := node.get_instance_id()
		var parent := node.get_parent()
		if parent is Rocket and not parent.is_in_group(&"rocket"):
			continue
		live[id] = true
		if not entries.has(id):
			var number := String(parent.name).trim_prefix("Rocket").to_int() if parent is Rocket else 0
			entries[id] = {"kind": _kind_of(node), "index": number, "under": true, "gone": -1.0}
		entries[id]["under"] = parent is Rocket
		if not parent is Rocket:
			level_effects += 1
	count = level_effects
	for id in entries.keys():
		var entry: Dictionary = entries[id]
		if live.has(id):
			entry["gone"] = -1.0
		else:
			entry["gone"] = maxf(entry["gone"], 0.0) + delta
			if entry["gone"] > FADE_SECONDS:
				entries.erase(id)
	board.queue_redraw()


## The listed lines, top to bottom: each rocket with the effects still under it, then the effects the level holds directly.
func _lines() -> Array:
	var rockets: Array = []
	var level: Array = []
	for id in entries:
		var entry: Dictionary = entries[id]
		if entry["kind"] == "Rocket":
			rockets.append(entry)
		elif not entry["under"]:
			level.append(entry)
	var order := func(a: Dictionary, b: Dictionary) -> bool:
		if a["index"] != b["index"]:
			return a["index"] < b["index"]
		return KINDS.find(a["kind"]) < KINDS.find(b["kind"])
	rockets.sort_custom(order)
	level.sort_custom(order)
	var lines: Array = []
	for rocket: Dictionary in rockets:
		lines.append({"entry": rocket, "depth": 1})
		var kids: Array = []
		for id in entries:
			var entry: Dictionary = entries[id]
			if entry["kind"] != "Rocket" and entry["under"] and entry["index"] == rocket["index"]:
				kids.append(entry)
		kids.sort_custom(order)
		for kid: Dictionary in kids:
			lines.append({"entry": kid, "depth": 2})
	for entry: Dictionary in level:
		lines.append({"entry": entry, "depth": 1})
	return lines


func _draw_board() -> void:
	var lines := _lines()
	var font := ThemeDB.fallback_font
	var height := PAD * 2.0 + ROW * (2.0 + lines.size())
	var origin := get_viewport().get_visible_rect().size * at
	board.draw_set_transform(origin, 0.0, Vector2.ONE * panel_scale)
	board.draw_style_box(_style(), Rect2(Vector2.ZERO, Vector2(WIDTH, height)))
	var y := PAD + ROW * 0.8
	board.draw_string(font, Vector2(PAD, y), "SCENE TREE", HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE - 1, ORANGE)
	y += ROW
	_row(font, y, 0, "Main", MUTED, 1.0)
	for line: Dictionary in lines:
		y += ROW
		var entry: Dictionary = line["entry"]
		var alpha := 1.0 if entry["gone"] < 0.0 else clampf(1.0 - entry["gone"] / FADE_SECONDS, 0.0, 1.0)
		var label: String = entry["kind"]
		if entry["index"] > 0:
			label += " %d" % entry["index"]
		_row(font, y, line["depth"], label, KIND_COLOURS[entry["kind"]], alpha)


func _row(font: Font, y: float, depth: int, text: String, colour: Color, alpha: float) -> void:
	var x := PAD + INDENT * depth
	var tint := Color(colour, alpha)
	if depth > 0:
		board.draw_circle(Vector2(x + 3.0, y - 3.5), 2.8, tint)
		x += 9.0
	board.draw_string(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, Color(CREAM, alpha) if depth > 0 else tint)


var _box: StyleBoxFlat


func _style() -> StyleBoxFlat:
	if _box == null:
		_box = StyleBoxFlat.new()
		_box.bg_color = Color(INK, 0.72)
		_box.border_color = ORANGE
		_box.set_border_width_all(2)
		_box.set_corner_radius_all(8)
	return _box
