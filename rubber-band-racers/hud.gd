class_name Hud
extends Control
## The game's own interface, drawn on the project's small base canvas and scaled up, so a UI pixel is a big pixel:
##  - a tag over every racer, in the world, about as wide as its cart: in the plain race how many seconds it is ahead of you
##    or behind you; at step 1 its progress along the path and the gap to you in metres; from step 2 a bar for the rope's
##    bonus to its top speed, rising to the right when a rival behind you is helped and to the left when one ahead is held back
##  - the cap marked on each bar from step 3, and a rival whose bonus is at the cap says so
##  - a strip with a dot for each racer, and one number: how far the first racer is ahead of the last, in seconds

const FONT := preload("res://fonts/LilitaOne-Regular.ttf")
const PANEL := Color(0.04, 0.09, 0.14, 0.86)
const INK := Color(0.03, 0.07, 0.11, 0.95)
const GAIN := Color("#43e6a0")
const LOSS := Color("#ff7561")
const GOLD := Color("#ffd23f")
const MUTED := Color("#b9c7d2")
## The strip shows this many seconds each way from you.
const STRIP_SECONDS := 10.0
## The tag is drawn in these design units and scaled to the cart; the bar is `BAR_WIDTH` wide at scale one.
const BAR_WIDTH := 60.0
const BAR_HEIGHT := 9.0
## The tallest tag, in design units, counting the pointer.
const TAG_HEIGHT := 46.0
## Spare room a tag needs before it goes back home, and the gaps between slots, in design units.
const RETURN_MARGIN := 3.0
const SLOT_GAP := 12.0
const SLOT_RISE := 3.0
## Where a tag may sit when it would lie over another: home, then to either side, then up (in tag widths and heights).
const SLOTS: Array[Vector2] = [Vector2.ZERO, Vector2(1.0, 0.0), Vector2(-1.0, 0.0), Vector2(2.0, 0.0), Vector2(-2.0, 0.0), Vector2(0.0, -1.0)]
## A bar's full scale on each side, as a fraction of pace.
const BAR_FULL := 0.08
## The smallest and largest width, in base-canvas pixels, a tag is scaled to.
const TAG_MIN_WIDTH := 38.0
## The overview shows carts very small, so its tags are drawn at least this wide.
const OVERVIEW_TAG_MIN_WIDTH := 66.0
const TAG_MAX_WIDTH := 64.0
## The cart as wide as the tag is scaled to: its length in metres.
const CART_METRES := 1.9

var race: Race
## Where the strip sits, how wide it is, and which side of it the number goes, set from the camera rig.
var strip_at := Vector2(240.0, 40.0)
var strip_width := 300.0
var labels_below := true
var label_size := 12
var guide := Label.new()
## The slot each racer's tag had last frame (see SLOTS).
var slot_of: Dictionary[Racer, int] = {}
## The picture area the tags covered on the last draw (the base canvas, in its own units), for tools that check the framing.
var tags_extent := Rect2()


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
	slot_of.clear()
	queue_redraw()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if race == null:
		return
	if race.view != Race.View.TRACK:
		_strip()
	# Place the tags, the nearest first, lifting a tag that would lie over one already placed; draw the farthest first.
	var order := race.racers.duplicate()
	var cam := race.camera.global_position
	order.sort_custom(func(a: Racer, b: Racer) -> bool:
		return cam.distance_to(a.global_position) < cam.distance_to(b.global_position))
	var placed: Array[Dictionary] = []
	for racer in order:
		var spot := _spot(racer)
		if spot.is_empty():
			continue
		spot["home"] = spot["at"]
		var home: Vector2 = spot["home"]
		var k: float = spot["k"]
		# A tag sits at home when home is clear, and goes back there only with room to spare, so it never flips between two slots
		# frame to frame. Blocked, it keeps the slot it had while that is still clear, else takes the first clear one.
		var last: int = slot_of.get(racer, 0)
		var chosen := -1
		var order_of_tries: Array = range(SLOTS.size())
		if last != 0:
			order_of_tries.erase(last)
			order_of_tries.insert(1, last)
		for i: int in order_of_tries:
			var margin := RETURN_MARGIN * k if (i == 0 and last != 0) else 0.0
			if _slot_is_clear(spot, home, k, i, margin, placed):
				chosen = i
				break
		if chosen < 0:
			chosen = 0
		spot["at"] = home + _slot_offset(chosen, k)
		slot_of[racer] = chosen
		placed.append(spot)
	placed.reverse()
	tags_extent = Rect2()
	for spot in placed:
		tags_extent = _tag_rect(spot) if tags_extent.size == Vector2.ZERO else tags_extent.merge(_tag_rect(spot))
		_draw_tag(spot)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## The offset of a tag slot from home, scaled with the tag.
func _slot_offset(i: int, k: float) -> Vector2:
	var t: Vector2 = SLOTS[i]
	return Vector2(t.x * (BAR_WIDTH + SLOT_GAP) * k, t.y * (TAG_HEIGHT + SLOT_RISE) * k)


## True when a tag at slot `i` lies inside the picture and clear of every tag already placed (grown by `margin`).
func _slot_is_clear(spot: Dictionary, home: Vector2, k: float, i: int, margin: float, placed: Array[Dictionary]) -> bool:
	var probe := spot.duplicate()
	probe["at"] = home + _slot_offset(i, k)
	var rect := _tag_rect(probe)
	if not Rect2(Vector2.ZERO, get_viewport_rect().size).encloses(rect):
		return false
	for other in placed:
		if rect.grow(margin).intersects(_tag_rect(other)):
			return false
	return true


# ---------- the strip ----------

func _ahead_seconds(r: Racer) -> float:
	return -r.gap / Race.PLAYER_TOP


func _strip() -> void:
	var half := strip_width * 0.5
	var box := StyleBoxFlat.new()
	box.bg_color = PANEL
	box.set_corner_radius_all(7)
	box.border_color = Color(1.0, 1.0, 1.0, 0.85)
	box.set_border_width_all(1)
	draw_style_box(box, Rect2(strip_at - Vector2(half + 8.0, 9.0), Vector2(strip_width + 16.0, 18.0)))
	draw_line(strip_at + Vector2(-half, 0.0), strip_at + Vector2(half, 0.0), Color(1.0, 1.0, 1.0, 0.3), 1.0)
	for k: float in [-1.0, 0.0, 1.0]:
		var x := strip_at.x + k * half
		draw_line(Vector2(x, strip_at.y - 4.0), Vector2(x, strip_at.y + 4.0), Color(1.0, 1.0, 1.0, 0.55), 1.0)
	# Dots: the rivals as their colour, you as a larger ring in the middle of the others.
	var first := 0.0
	var last := 0.0
	for r in race.rivals:
		var ahead := _ahead_seconds(r)
		first = maxf(first, ahead)
		last = minf(last, ahead)
		var x := strip_at.x + clampf(ahead / STRIP_SECONDS, -1.0, 1.0) * half
		draw_circle(Vector2(x, strip_at.y), 6.4, Color.WHITE)
		draw_circle(Vector2(x, strip_at.y), 5.0, r.colour)
	draw_circle(strip_at, 7.4, Color.WHITE)
	draw_circle(strip_at, 6.0, race.you.colour)
	# One number: first to last, in seconds.
	var spread := first - last
	var y := strip_at.y + (30.0 if labels_below else -17.0)
	_text("FIELD %.1f s" % spread, Vector2(strip_at.x, y), label_size + 6, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	var edge_y := strip_at.y + (17.0 if labels_below else -13.0)
	_text("-%d s" % int(STRIP_SECONDS), Vector2(strip_at.x - half + 4.0, edge_y), 9, MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	_text("+%d s" % int(STRIP_SECONDS), Vector2(strip_at.x + half - 4.0, edge_y), 9, MUTED, HORIZONTAL_ALIGNMENT_RIGHT)


# ---------- the tags over the racers ----------

## Where a racer's tag goes on the picture and how big it is: its point over the head, and the scale that makes the bar about as
## wide as the cart. Empty when the racer is behind the camera or well off the picture.
func _spot(r: Racer) -> Dictionary:
	var head := r.head_point()
	if race.camera.is_position_behind(head):
		return {}
	var at := race.camera.unproject_position(head)
	var side := race.camera.global_transform.basis.x * (CART_METRES * 0.5)
	var cart_px := race.camera.unproject_position(head + side).distance_to(race.camera.unproject_position(head - side))
	var floor_width := OVERVIEW_TAG_MIN_WIDTH if race.view == Race.View.OVERVIEW else TAG_MIN_WIDTH
	var width := clampf(cart_px, floor_width, TAG_MAX_WIDTH)
	var view_size := get_viewport_rect().size
	# A racer well off the picture has no tag; one at the edge keeps its tag pulled in.
	if at.x < -width or at.x > view_size.x + width:
		return {}
	at.x = clampf(at.x, width * 0.6, view_size.x - width * 0.6)
	return {"racer": r, "at": at, "k": width / BAR_WIDTH}


## The picture area a tag covers.
func _tag_rect(spot: Dictionary) -> Rect2:
	var k: float = spot["k"]
	var at: Vector2 = spot["at"]
	var racer: Racer = spot["racer"]
	# Your name pill is smaller than the other tags, so it is not counted as a tall bar.
	var size := (Vector2(BAR_WIDTH, 23.0) if racer == race.you else Vector2(BAR_WIDTH + 8.0, TAG_HEIGHT)) * k
	return Rect2(at - Vector2(size.x * 0.5, size.y), size)


func _draw_tag(spot: Dictionary) -> void:
	var r: Racer = spot["racer"]
	var k: float = spot["k"]
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if spot["at"] != spot["home"]:
		var home: Vector2 = spot["home"]
		draw_line(spot["at"], home - Vector2(0.0, 2.0), r.colour, 2.0 * k)
		draw_circle(home - Vector2(0.0, 2.0), 2.5 * k, r.colour)
	draw_set_transform(spot["at"], 0.0, Vector2(k, k))
	if r == race.you:
		_name_tag(r, "YOU")
	elif race.step == RubberBand.Step.PLAIN:
		_name_tag(r, "%+.1f s" % _ahead_seconds(r))
	elif race.step == RubberBand.Step.PROGRESS:
		_progress_tag(r)
	else:
		_bar(r)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## A pill in the racer's colour with one short text, in design units (the origin is the point over the head).
func _name_tag(r: Racer, text: String) -> void:
	var size := Vector2(BAR_WIDTH, 18.0)
	_pill(Vector2(-size.x * 0.5, -size.y - 5.0), size, r.colour, Color.WHITE)
	_pointer(r.colour)
	_text(text, Vector2(0.0, -10.0), 15, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)


## Step 1: where the racer is along the path, and the gap to you, both in metres.
func _progress_tag(r: Racer) -> void:
	var size := Vector2(BAR_WIDTH, 30.0)
	_pill(Vector2(-size.x * 0.5, -size.y - 5.0), size, PANEL, r.colour)
	_pointer(r.colour)
	var along := fposmod(r.distance, race.track.lap)
	_text("%d m" % int(along), Vector2(0.0, -23.0), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_text("%+.1f m" % _ahead_metres(r), Vector2(0.0, -9.0), 13, GOLD, HORIZONTAL_ALIGNMENT_CENTER)


func _ahead_metres(r: Racer) -> float:
	return -r.gap


## Steps 2 to 4: the rope's bonus as a bar about as wide as the cart, with its number over it.
func _bar(r: Racer) -> void:
	var in_zone := race.step >= RubberBand.Step.SMOOTH and race.race_metres - r.distance < RubberBand.FINISH_ZONE_METRES
	var pinned := race.step >= RubberBand.Step.CAP and absf(r.bonus_target) >= RubberBand.BONUS_CAP - 0.00001 and not in_zone
	var edge := GOLD if pinned else r.colour
	var size := Vector2(BAR_WIDTH + 8.0, 38.0 if race.step >= RubberBand.Step.CAP else 30.0)
	_pill(Vector2(-size.x * 0.5, -size.y - 5.0), size, PANEL, edge)
	_pointer(edge)
	var label := "OFF" if in_zone else ("CAP" if pinned else "%+.1f%%" % (r.bonus * 100.0))
	var label_col := MUTED if in_zone else (GOLD if pinned else (GAIN if r.bonus >= 0.0 else LOSS))
	var top := -size.y - 5.0
	_text(label, Vector2(0.0, top + 15.0), 15, label_col, HORIZONTAL_ALIGNMENT_CENTER)
	var origin := Vector2(-BAR_WIDTH * 0.5, top + 19.0)
	var bar := Vector2(BAR_WIDTH, BAR_HEIGHT)
	draw_rect(Rect2(origin, bar), Color(1.0, 1.0, 1.0, 0.18))
	var mid := origin.x + BAR_WIDTH * 0.5
	var fill := BAR_WIDTH * 0.5 * clampf(absf(r.bonus) / BAR_FULL, 0.0, 1.0)
	var col := GAIN if r.bonus >= 0.0 else LOSS
	if fill > 0.5:
		var x0 := mid if r.bonus >= 0.0 else mid - fill
		draw_rect(Rect2(Vector2(x0, origin.y), Vector2(fill, BAR_HEIGHT)), col)
		draw_rect(Rect2(Vector2(x0, origin.y), Vector2(fill, 2.0)), Color(1.0, 1.0, 1.0, 0.4))
	draw_line(Vector2(mid, origin.y - 1.5), Vector2(mid, origin.y + BAR_HEIGHT + 1.5), Color.WHITE, 1.5)
	# From step 3 the cap is marked on both sides and named.
	if race.step >= RubberBand.Step.CAP:
		for side: float in [-1.0, 1.0]:
			var cx: float = mid + side * BAR_WIDTH * 0.5 * (RubberBand.BONUS_CAP / BAR_FULL)
			draw_line(Vector2(cx, origin.y - 2.5), Vector2(cx, origin.y + BAR_HEIGHT + 2.5), GOLD, 2.0)
		_text("CAP %d%%" % int(round(RubberBand.BONUS_CAP * 100.0)), Vector2(0.0, origin.y + BAR_HEIGHT + 9.0), 9, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	# From step 4 the target is marked: the bar follows it, a couple of seconds behind.
	if race.step >= RubberBand.Step.SMOOTH:
		var tx := mid + BAR_WIDTH * 0.5 * clampf(r.bonus_target / BAR_FULL, -1.0, 1.0)
		var base := origin.y + BAR_HEIGHT + 5.0
		draw_colored_polygon(PackedVector2Array([Vector2(tx - 3.0, base), Vector2(tx + 3.0, base), Vector2(tx, origin.y + BAR_HEIGHT)]), Color.WHITE)


# ---------- drawing helpers ----------

func _pointer(colour: Color) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(-4.0, -5.5), Vector2(4.0, -5.5), Vector2(0.0, 0.0)]), colour)


func _pill(at: Vector2, size: Vector2, fill: Color, edge: Color) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(5)
	box.border_color = edge
	box.set_border_width_all(2)
	draw_style_box(box, Rect2(at, size))


func _text(text: String, at: Vector2, size: int, colour: Color, align: HorizontalAlignment, outlined := true) -> void:
	var width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
	var origin := at
	match align:
		HORIZONTAL_ALIGNMENT_CENTER:
			origin.x -= width * 0.5
		HORIZONTAL_ALIGNMENT_RIGHT:
			origin.x -= width
	if outlined:
		draw_string_outline(FONT, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, 3, INK)
	draw_string(FONT, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, colour)
