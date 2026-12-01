class_name Hud
extends Control
## The game's own interface, drawn on the project's small base canvas and scaled up, so a UI pixel is a big pixel:
##  - a gap strip: you in the middle, each rival as a dot at how many seconds it is ahead of you or behind you
##  - a tag over each rival: from step 1 its progress gap to you in metres, from step 2 a bar that shows the rope's bonus
##    to its top speed, rising to the right when a rival behind you is helped and to the left when one ahead is held back,
##    with the cap marked from step 3 and the target (where the rope wants the bonus) marked once it is smoothed

const FONT := preload("res://fonts/LilitaOne-Regular.ttf")
const PANEL := Color(0.05, 0.1, 0.14, 0.78)
const EDGE := Color("#ffffff")
const INK := Color(0.04, 0.08, 0.12, 0.95)
const GAIN := Color("#43e6a0")
const LOSS := Color("#ff7561")
const GOLD := Color("#ffd23f")
const MUTED := Color("#9fb0bd")
## The strip shows this many seconds each way from you.
const STRIP_SECONDS := 10.0
const BAR_SIZE := Vector2(46.0, 6.0)
## The bar's full scale on each side, as a fraction of pace.
const BAR_FULL := 0.10
## A tag is full size this close to the camera and shrinks with distance, down to this fraction.
const TAG_NEAR := 11.0
const TAG_MIN_SCALE := 0.5

var race: Race
var strip_at := Vector2(240.0, 40.0)
## The strip is this wide, and its labels sit under it (or over it, when it rests at the bottom of the picture).
var strip_width := 300.0
var labels_below := true
## The size of the numbers on the strip.
var label_size := 9
var guide := Label.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	guide.position = Vector2(6.0, 4.0)
	guide.add_theme_font_size_override(&"font_size", 8)
	guide.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	guide.add_theme_constant_override(&"outline_size", 3)
	guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(guide)


func reset() -> void:
	queue_redraw()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if race == null:
		return
	_strip()
	for rival in race.rivals:
		_tag(rival)
	_you()


# ---------- the strip ----------

func _strip() -> void:
	var half := strip_width * 0.5
	var box := StyleBoxFlat.new()
	box.bg_color = PANEL
	box.set_corner_radius_all(6)
	box.border_color = Color(1.0, 1.0, 1.0, 0.85)
	box.set_border_width_all(1)
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.3)
	box.shadow_size = 2
	draw_style_box(box, Rect2(strip_at - Vector2(half + 7.0, 8.0), Vector2(strip_width + 14.0, 16.0)))
	draw_line(strip_at + Vector2(-half, 0.0), strip_at + Vector2(half, 0.0), Color(1.0, 1.0, 1.0, 0.25), 1.0)
	for k: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		var x := strip_at.x + k * half
		draw_line(Vector2(x, strip_at.y - 3.0), Vector2(x, strip_at.y + 3.0), Color(1.0, 1.0, 1.0, 0.5), 1.0)
	var axis_y := 16.0 if labels_below else -11.0
	_text("%d s" % int(STRIP_SECONDS), strip_at + Vector2(half - 2.0, axis_y), 8, MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	_text("%d s" % int(STRIP_SECONDS), strip_at + Vector2(-half + 2.0, axis_y), 8, MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	_text("AHEAD", strip_at + Vector2(half * 0.5, axis_y), 8, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	_text("BEHIND", strip_at + Vector2(-half * 0.5, axis_y), 8, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	# You: a small gold wedge in the middle. Rivals: dots, with their gap in seconds, alternating above and below.
	draw_colored_polygon(PackedVector2Array([strip_at + Vector2(-4.0, -7.0), strip_at + Vector2(4.0, -7.0), strip_at + Vector2(0.0, -1.0)]), race.you.colour.lightened(0.15))
	var order := race.rivals.duplicate()
	order.sort_custom(func(a: Racer, b: Racer) -> bool: return a.gap > b.gap)
	for i in order.size():
		var r: Racer = order[i]
		var ahead := -r.gap / Race.PLAYER_TOP
		var x := strip_at.x + clampf(ahead / STRIP_SECONDS, -1.0, 1.0) * half
		draw_circle(Vector2(x, strip_at.y), 4.4, Color.WHITE)
		draw_circle(Vector2(x, strip_at.y), 3.2, r.colour)
		var row: float = [-12.0, 24.0, 35.0][i % 3]
		if not labels_below:
			row = -22.0 - 10.0 * float(i % 3)
		_text("%+.1f" % ahead, Vector2(x, strip_at.y + row), label_size, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)


# ---------- the tags over the rivals ----------

func _tag(r: Racer) -> void:
	if race.step == RubberBand.Step.PLAIN:
		return
	var head := r.head_point()
	if race.camera.is_position_behind(head):
		return
	_scaled(race.camera.unproject_position(head), head)
	if race.step == RubberBand.Step.PROGRESS:
		_progress_tag(r, Vector2.ZERO)
	else:
		_bar(r, Vector2.ZERO)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Draw what follows at `at`, smaller the farther the thing it labels is from the camera.
func _scaled(at: Vector2, world: Vector3) -> void:
	var k := clampf(TAG_NEAR / race.camera.global_position.distance_to(world), TAG_MIN_SCALE, 1.0)
	draw_set_transform(at, 0.0, Vector2(k, k))


func _progress_tag(r: Racer, at: Vector2) -> void:
	var text := "%+.1f m" % -r.gap
	var size := Vector2(38.0, 12.0)
	_pill(at - Vector2(size.x * 0.5, size.y), size, PANEL, r.colour)
	_text(text, at + Vector2(0.0, -2.5), 9, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)


func _bar(r: Racer, at: Vector2) -> void:
	var in_zone := race.step >= RubberBand.Step.SMOOTH and race.race_metres - r.distance < RubberBand.FINISH_ZONE_METRES
	var pinned := race.step >= RubberBand.Step.CAP and absf(r.bonus_target) >= RubberBand.BONUS_CAP - 0.00001 and not in_zone
	var origin := at + Vector2(-BAR_SIZE.x * 0.5, -9.0)
	var edge := r.colour
	if pinned:
		edge = GOLD
	_pill(origin - Vector2(4.0, 13.0), BAR_SIZE + Vector2(8.0, 19.0), PANEL, edge)
	var label := "OFF" if in_zone else ("CAP" if pinned else "%+.1f%%" % (r.bonus * 100.0))
	var label_col := MUTED if in_zone else (GOLD if pinned else (GAIN if r.bonus >= 0.0 else LOSS))
	_text(label, origin + Vector2(BAR_SIZE.x * 0.5, -3.0), 9, label_col, HORIZONTAL_ALIGNMENT_CENTER)
	# The track of the bar and its zero.
	draw_rect(Rect2(origin, BAR_SIZE), Color(1.0, 1.0, 1.0, 0.16))
	var mid := origin.x + BAR_SIZE.x * 0.5
	var width := BAR_SIZE.x * 0.5 * clampf(absf(r.bonus) / BAR_FULL, 0.0, 1.0)
	var col := GAIN if r.bonus >= 0.0 else LOSS
	if width > 0.4:
		var x0 := mid if r.bonus >= 0.0 else mid - width
		draw_rect(Rect2(Vector2(x0, origin.y), Vector2(width, BAR_SIZE.y)), col)
		draw_rect(Rect2(Vector2(x0, origin.y), Vector2(width, 1.5)), Color(1.0, 1.0, 1.0, 0.4))
	draw_line(Vector2(mid, origin.y - 1.0), Vector2(mid, origin.y + BAR_SIZE.y + 1.0), Color.WHITE, 1.0)
	# From step 3 the cap is marked on both sides.
	if race.step >= RubberBand.Step.CAP:
		for side: float in [-1.0, 1.0]:
			var cx: float = mid + side * BAR_SIZE.x * 0.5 * (RubberBand.BONUS_CAP / BAR_FULL)
			draw_line(Vector2(cx, origin.y - 2.0), Vector2(cx, origin.y + BAR_SIZE.y + 2.0), GOLD, 1.0)
	# From step 4 the target is marked: the bar follows it, a couple of seconds behind.
	if race.step >= RubberBand.Step.SMOOTH:
		var tx := mid + BAR_SIZE.x * 0.5 * clampf(r.bonus_target / BAR_FULL, -1.0, 1.0)
		draw_colored_polygon(PackedVector2Array([Vector2(tx - 2.5, origin.y + BAR_SIZE.y + 4.5), Vector2(tx + 2.5, origin.y + BAR_SIZE.y + 4.5), Vector2(tx, origin.y + BAR_SIZE.y + 0.5)]), Color.WHITE)


func _you() -> void:
	var head := race.you.head_point(0.52)
	if race.camera.is_position_behind(head):
		return
	_scaled(race.camera.unproject_position(head), head)
	var size := Vector2(30.0, 12.0)
	_pill(Vector2(-size.x * 0.5, -size.y), size, race.you.colour, Color.WHITE)
	_text("YOU", Vector2(0.0, -2.5), 9, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	draw_set_transform_matrix(Transform2D.IDENTITY)


# ---------- drawing helpers ----------

func _pill(at: Vector2, size: Vector2, fill: Color, edge: Color) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(4)
	box.border_color = edge
	box.set_border_width_all(1)
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.3)
	box.shadow_size = 2
	draw_style_box(box, Rect2(at, size))


func _text(text: String, at: Vector2, size: int, colour: Color, align: HorizontalAlignment, outlined := true) -> void:
	var width := FONT.get_string_size(text, align, -1.0, size).x
	var origin := at
	match align:
		HORIZONTAL_ALIGNMENT_CENTER:
			origin.x -= width * 0.5
		HORIZONTAL_ALIGNMENT_RIGHT:
			origin.x -= width
	if outlined:
		draw_string_outline(FONT, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, 3, INK)
	draw_string(FONT, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, colour)
