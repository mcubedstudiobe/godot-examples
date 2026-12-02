class_name Hud
extends CanvasLayer
## The frame-time graph, and the list of waiting jobs under it. Drawn on the 480 x 270 base canvas, so a UI pixel stays big on a phone.
##
## Every bar is the set-up work one frame really took, read from the clock around the work: it is never set by hand. A frame with no set-up work is a flat tick. A bar that
## runs off the top is drawn to the top and its value printed beside it.

## How many frames the graph remembers: seven seconds at 60 frames a second.
const HISTORY := 420
## The top of the graph, in microseconds.
const TOP_USEC := 6000
## A bar over this is drawn red: the frame ran well over its budget.
const RED_AT_USEC := 5000
const TEAL := Color("#3fe0c5")
const RED := Color("#ff4d5e")
const YELLOW := Color("#ffd23f")
const INK := Color("#fff4e6")
## How many jobs of the list are drawn as chips.
const CHIPS := 26

var queue: SetupQueue
var samples := PackedInt32Array()
## A short text for the bar of the same frame, such as what one spectator cost; it travels with the bar.
var notes: Array[String] = []
var pending_note := ""
var pending_usec := 0
var pending_ran := 0
var last_usec := 0
var canvas := Control.new()
var panel := StyleBoxFlat.new()
var chip_box := StyleBoxFlat.new()
var shown := true


func _ready() -> void:
	layer = 5
	process_priority = 100
	samples.resize(HISTORY)
	notes.resize(HISTORY)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.draw.connect(_draw_hud)
	add_child(canvas)
	panel.bg_color = Color(0.06, 0.07, 0.16, 0.82)
	panel.border_color = Color(1.0, 0.96, 0.9, 0.85)
	panel.set_border_width_all(2)
	panel.set_corner_radius_all(7)
	chip_box.set_corner_radius_all(2)


## Work the set-up did this frame: the time it took and the jobs it ran.
func work(usec: int, ran: int, _left: int) -> void:
	pending_usec += usec
	pending_ran += ran


## Name the bar of this frame: the label is drawn beside it, and scrolls away with it.
func tag(text: String) -> void:
	pending_note = text


func clear() -> void:
	samples.fill(0)
	notes.fill("")
	pending_note = ""
	pending_usec = 0
	pending_ran = 0
	last_usec = 0


func _process(_delta: float) -> void:
	for i in HISTORY - 1:
		samples[i] = samples[i + 1]
		notes[i] = notes[i + 1]
	samples[HISTORY - 1] = pending_usec
	notes[HISTORY - 1] = pending_note
	pending_note = ""
	last_usec = pending_usec
	pending_usec = 0
	pending_ran = 0
	canvas.queue_redraw()


func _draw_hud() -> void:
	if not shown:
		return
	var size := get_viewport().get_visible_rect().size
	var tall := size.y > size.x
	var box := Rect2(12.0, 169.0, size.x - 24.0, 143.0) if tall else Rect2(12.0, 48.0, size.x - 24.0, 56.0)
	var font := ThemeDB.fallback_font
	canvas.draw_style_box(panel, box)
	var title_size := 11 if tall else 9
	canvas.draw_string(font, box.position + Vector2(8.0, title_size + 4.0), "SET-UP TIME PER FRAME", HORIZONTAL_ALIGNMENT_LEFT, -1.0, title_size, INK)
	var top_label := "%d ms" % (TOP_USEC / 1000)
	canvas.draw_string(font, box.position + Vector2(box.size.x - 8.0 - font.get_string_size(top_label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, title_size).x, title_size + 4.0), top_label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, title_size, Color(INK, 0.7))
	var plot := Rect2(box.position + Vector2(8.0, title_size + 9.0), Vector2(box.size.x - 16.0, box.size.y - title_size - 15.0))
	canvas.draw_rect(plot, Color(0.0, 0.0, 0.0, 0.35))
	var width := plot.size.x / HISTORY
	var scale_y := plot.size.y / TOP_USEC
	var spike_label := ""
	var spike_at := Vector2.ZERO
	var note_text := ""
	var note_at := Vector2.ZERO
	for i in HISTORY:
		var usec := samples[i]
		var x := plot.position.x + i * width
		if usec <= 0:
			canvas.draw_rect(Rect2(x, plot.end.y - 1.0, width, 1.0), Color(INK, 0.35))
			continue
		var h := minf(usec * scale_y, plot.size.y)
		var colour := RED if usec > RED_AT_USEC else TEAL
		if usec * scale_y > plot.size.y:
			canvas.draw_rect(Rect2(x - width * 1.5, plot.end.y - h, width * 4.0, h), Color(RED, 0.28))
		canvas.draw_rect(Rect2(x, plot.end.y - h, maxf(width, 1.0), h), colour)
		if usec * scale_y > plot.size.y:
			spike_label = "%d ms" % roundi(usec / 1000.0)
			spike_at = Vector2(x, plot.position.y)
		if notes[i] != "":
			note_text = notes[i]
			note_at = Vector2(x, plot.end.y - h)
	# The budget line, over the bars: four milliseconds.
	var line_y := plot.end.y - SetupQueue.BUDGET_USEC * scale_y
	canvas.draw_rect(Rect2(plot.position.x, line_y - 0.75, plot.size.x, 1.5), YELLOW)
	var budget_size := 14 if tall else 10
	var budget_text := "BUDGET %d ms" % (SetupQueue.BUDGET_USEC / 1000)
	# On a tall window the label sits on its line; on a wide one the graph is too short for that, so it joins the title row.
	var label_at := Vector2(plot.position.x + 4.0, line_y - 4.0) if tall else box.position + Vector2(8.0 + font.get_string_size("SET-UP TIME PER FRAME", HORIZONTAL_ALIGNMENT_LEFT, -1.0, title_size).x + 14.0, title_size + 4.0)
	canvas.draw_string(font, label_at, budget_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, budget_size if tall else title_size, YELLOW)
	if spike_label != "":
		var spike_size := 22 if tall else 14
		var text_width := font.get_string_size(spike_label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, spike_size).x
		var text_x := spike_at.x - text_width - 6.0 if spike_at.x > plot.position.x + plot.size.x * 0.5 else spike_at.x + 8.0
		canvas.draw_string(font, Vector2(text_x, plot.position.y + spike_size + 4.0), spike_label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, spike_size, Color.WHITE)
	if note_text != "":
		var note_size := 18 if tall else 12
		var note_width := font.get_string_size(note_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, note_size).x
		var note_x := note_at.x - note_width - 8.0 if note_at.x > plot.position.x + plot.size.x * 0.5 else note_at.x + 10.0
		canvas.draw_string(font, Vector2(note_x, note_at.y - 6.0 if note_at.y > plot.position.y + note_size + 2.0 else plot.position.y + note_size), note_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, note_size, Color.WHITE)
	_draw_list(box, tall, font)


## The waiting jobs, front of the list first: a square for a job that seats one spectator, a wide chip for a whole row, a small one for a step that dresses one.
func _draw_list(box: Rect2, tall: bool, font: Font) -> void:
	var strip := Rect2(box.position.x, box.end.y + 4.0, box.size.x, 22.0 if tall else 12.0)
	canvas.draw_style_box(panel, strip)
	var label_size := 11 if tall else 8
	canvas.draw_string(font, strip.position + Vector2(8.0, strip.size.y * 0.5 + label_size * 0.36), "JOBS", HORIZONTAL_ALIGNMENT_LEFT, -1.0, label_size, INK)
	var count_size := 18 if tall else 10
	var count_text := "%d" % queue.jobs.size()
	canvas.draw_string(font, strip.position + Vector2(44.0 if tall else 34.0, strip.size.y * 0.5 + count_size * 0.36), count_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, count_size, YELLOW)
	var x := strip.position.x + (92.0 if tall else 66.0)
	var mid := strip.position.y + strip.size.y * 0.5
	var chip_h := 14.0 if tall else 8.0
	for i in mini(queue.jobs.size(), CHIPS):
		var kind: StringName = queue.jobs[i].get_method()
		var w := chip_h
		var colour := TEAL
		if kind == &"row":
			w = chip_h * 2.6
			colour = Color("#ff9f43")
		elif kind != &"seat":
			w = chip_h * 0.55
			colour = Color("#b9a4ff")
		if x + w > strip.end.x - 6.0:
			break
		chip_box.bg_color = colour
		canvas.draw_style_box(chip_box, Rect2(x, mid - chip_h * 0.5, w, chip_h))
		x += w + 2.0
	if queue.jobs.size() > CHIPS and x < strip.end.x - 14.0:
		canvas.draw_string(font, Vector2(x + 2.0, mid + label_size * 0.36), "...", HORIZONTAL_ALIGNMENT_LEFT, -1.0, label_size, INK)
