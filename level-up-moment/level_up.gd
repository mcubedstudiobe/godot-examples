class_name LevelUp
extends Control
## The XP bar, the level number, and the whole lesson. A bar fills as the gardener pulls turnips, and when it tops out
## the level goes from four to five. Press 0 for the plain level-up, then 1 to 5 to add each step on top of the one before.
## Every knob is a named constant here, and the randomness is seeded, so a run is the same every time.
##
##   step 1  the bar's fill is eased in (Tween.EASE_IN), so it picks up speed as it nears the end
##   step 2  when the bar tops out, a hold of a quarter of a second with nothing happening and no sound
##   step 3  a shockwave: a ring shader that expands from the bar and fades
##   step 4  the banner arrives oversized and bounces down to its real size (Tween.TRANS_BACK)
##   step 5  each stat counts up to its new value, with a soft tick for every step

enum Stage { PLAIN, EASE_FILL, HOLD, RING, BANNER, STATS }

## The bar has topped out (before the hold).
signal topped_out
## The hold is over: the level-up begins.
signal released
## The whole level-up has played.
signal finished
## A stat has stepped to a new value.
signal stat_ticked(stat: int, value: int)
## The bar has crossed another chunk of XP while it fills.
signal chunk_filled(chunk: int, pitch: float)

const BLIP := preload("res://sounds/blip.wav")
const WHOOSH := preload("res://sounds/whoosh.wav")
const FANFARE := preload("res://sounds/fanfare.wav")
const TICK := preload("res://sounds/tick.wav")
const FONT := preload("res://fonts/LilitaOne-Regular.ttf")
const RING_SHADER := preload("res://ring.gdshader")

const SEED := 20261201
## Level four to level five.
const START_LEVEL := 4
const XP_PER_LEVEL := 1000
const START_XP := 430
## What is left in the bar after the level-up: the giant turnip was worth more than the bar needed.
const CARRY_XP := 130
## The UI is drawn on a small canvas (the project's base size) and scaled up, so a UI pixel is a big pixel.
const OUTLINE_COLOUR := Color("#14232b")
const GOLD := Color("#ffe45e")
const CREAM := Color("#fff4d6")
const GREEN := Color("#8be04a")
## A small pull: the orb flies to the bar in ORB_SECONDS, and the bar tops up over TOP_UP_SECONDS.
## Where things sit on the tall screen, as fractions of its height: the bar high under the heading, the stats under it on the
## left, and the banner just under the stats, above the gardener's head (it may cross the hoisted turnip, never the face, the bar
## or the numbers). Nothing sits where a caption row would.
const BAR_TOP := 0.2
const BANNER_AT := 0.45
const STATS_AT := 0.27
## The tall screen draws the stats panel a little smaller, so the banner fits between it and the gardener's face.
const TALL_STATS_SCALE := 0.85
## On the wide screen the UI keeps to the left and the gardener stands to the right. The top quarter of the frame is left free,
## for a heading or a caption, so the banner, bar and stats stack below it.
const WIDE_BAR_AT := Vector2(16.0, 108.0)
const WIDE_BANNER_AT := Vector2(130.0, 82.0)
const WIDE_STATS_AT := Vector2(8.0, 154.0)
## The stats panel is drawn smaller on the wide screen, so the banner, bar and stats stack above the bottom of the frame.
const WIDE_STATS_SCALE := 0.58
const BANNER_START_SCALE_WIDE := 1.3
const ORB_SECONDS := 0.5
const TOP_UP_SECONDS := 0.3
## Step one: the last pull fills the bar to the top over FILL_SECONDS. In the plain version the fill is linear. With the
## step on it is eased in: slow at the start, fast at the end.
const FILL_SECONDS := 1.5
const FILL_TRANS := Tween.TRANS_QUART
const FILL_EASE := Tween.EASE_IN
## A soft blip plays each time the bar crosses another CHUNK_XP while it fills, climbing a major scale, so the ear hears
## the fill speed up.
const CHUNK_XP := 30.0
const CHUNK_SEMITONES := [0, 2, 4, 5, 7, 9, 11, 12, 14, 16]
const BLIP_VOLUME_DB := -9.0
## The blips stop this far (in XP) short of the top, so the last one has died away before the hold begins: the hold is silent.
const BLIPS_STOP_BEFORE_TOP := 70.0
## Step two: the bar sits full with nothing happening, no sound and no motion in the UI, for this long.
const HOLD_SECONDS := 0.25
## Step three: the ring grows from RING_START_RADIUS to RING_END_RADIUS (UI pixels) in RING_SECONDS, from a thin line to a
## wider soft band, fading as it goes.
const RING_SECONDS := 0.8
const RING_END_RADIUS := 190.0
const RING_THICKNESS_FROM := 10.0
const RING_THICKNESS_TO := 24.0
const RING_PEAK_ALPHA := 0.95
const RING_VOLUME_DB := -4.0
## Step four: the banner starts at BANNER_START_SCALE times its size and comes down to 1.0 in BANNER_SECONDS with a back
## transition, which overshoots (dips under 1.0) and settles. It starts BANNER_DELAY after the level-up.
const BANNER_START_SCALE := 1.55
const BANNER_SECONDS := 0.7
const BANNER_DELAY := 0.12
const BANNER_FADE_IN := 0.12
const FANFARE_VOLUME_DB := -6.0
## Step five: each stat counts up one step every STAT_STEP_SECONDS and ticks on each, one stat after the other.
const STATS := [["POWER", 41, 7], ["GRIP", 23, 6], ["LUCK", 12, 4]]
const STAT_ROW := 40.0
const STAT_STEP_SECONDS := 0.1
const STAT_GAP_SECONDS := 0.18
const STATS_PANEL_DELAY := 0.55
const TICK_VOLUME_DB := -7.0
## After the last tick the level-up lingers this long, then the banner and the panel fade.
const LINGER_SECONDS := 0.9
const FADE_OUT_SECONDS := 0.35

@export var stage: Stage = Stage.STATS

var level := START_LEVEL
var carry := 0
var rng := RandomNumberGenerator.new()
var run := 0
var layout_size := Vector2.ZERO

var badge := Panel.new()
var level_label := Label.new()
var xp_tag := Label.new()
var bar := ProgressBar.new()
var ring := ColorRect.new()
var ring_material := ShaderMaterial.new()
var banner := Control.new()
var banner_title := Label.new()
var stats_panel := Panel.new()
var stat_names: Array[Label] = []
var stat_values: Array[Label] = []
var orbs: Array[Control] = []
var floaters: Array[Label] = []

var blip_player := AudioStreamPlayer.new()
var whoosh_player := AudioStreamPlayer.new()
var fanfare_player := AudioStreamPlayer.new()
var tick_player := AudioStreamPlayer.new()

var fill_tween: Tween
var ring_tween: Tween
var banner_tween: Tween
var stats_tween: Tween
## Every short-lived tween (an orb's flight, its label, the bar's top-up, the fade-out), so a reset can cancel them all.
var side_tweens: Array[Tween] = []
var filling := false
var next_chunk := 0
var fill_start := 0.0
var ring_radius := 0.0
var ring_alpha := 0.0
var stat_now: Array[int] = [0, 0, 0]
var ticks := 0
var banner_bounds := Vector2(340.0, 100.0)
var banner_start := BANNER_START_SCALE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_bar()
	_build_ring()
	_build_banner()
	_build_stats()
	for entry in [[blip_player, BLIP, BLIP_VOLUME_DB], [whoosh_player, WHOOSH, RING_VOLUME_DB],
			[fanfare_player, FANFARE, FANFARE_VOLUME_DB], [tick_player, TICK, TICK_VOLUME_DB]]:
		var player: AudioStreamPlayer = entry[0]
		player.stream = entry[1]
		player.volume_db = entry[2]
		add_child(player)
	reset()


func _physics_process(_delta: float) -> void:
	# While the bar fills, count the chunks it has crossed: one soft blip each. They bunch up as the fill speeds up.
	if filling:
		while next_chunk < CHUNK_SEMITONES.size() and _chunk_value(next_chunk) <= float(XP_PER_LEVEL) - BLIPS_STOP_BEFORE_TOP and bar.value >= _chunk_value(next_chunk):
			var pitch := pow(2.0, float(CHUNK_SEMITONES[next_chunk]) / 12.0)
			blip_player.pitch_scale = pitch
			blip_player.play()
			chunk_filled.emit(next_chunk, pitch)
			next_chunk += 1


## The XP value of the n-th chunk boundary above the value the fill started at.
func _chunk_value(n: int) -> float:
	return fill_start + CHUNK_XP * float(n + 1)


func _build_label(label: Label, size: int, colour: Color, outline: int) -> void:
	label.add_theme_font_override(&"font", FONT)
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", colour)
	label.add_theme_color_override(&"font_outline_color", OUTLINE_COLOUR)
	label.add_theme_constant_override(&"outline_size", outline)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _build_bar() -> void:
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var disc := StyleBoxFlat.new()
	disc.bg_color = GOLD
	disc.set_corner_radius_all(40)
	disc.set_border_width_all(3)
	disc.border_color = OUTLINE_COLOUR
	disc.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	disc.shadow_size = 3
	disc.shadow_offset = Vector2(0.0, 2.0)
	badge.add_theme_stylebox_override(&"panel", disc)
	add_child(badge)
	_build_label(level_label, 28, Color("#2a1c05"), 0)
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	level_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	badge.add_child(level_label)
	bar.max_value = XP_PER_LEVEL
	bar.step = 0.0
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.07, 0.15, 0.18, 0.88)
	track.set_corner_radius_all(11)
	track.set_border_width_all(3)
	track.border_color = OUTLINE_COLOUR
	var fill := StyleBoxFlat.new()
	fill.bg_color = GREEN
	fill.set_corner_radius_all(8)
	fill.set_border_width_all(2)
	fill.border_color = Color("#4f9a26")
	fill.expand_margin_left = 0.0
	bar.add_theme_stylebox_override(&"background", track)
	bar.add_theme_stylebox_override(&"fill", fill)
	add_child(bar)
	xp_tag.text = "XP"
	_build_label(xp_tag, 13, CREAM, 4)
	add_child(xp_tag)


func _build_ring() -> void:
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.color = Color.WHITE
	ring_material.shader = RING_SHADER
	ring.material = ring_material
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(ring)


func _build_banner() -> void:
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.size = banner_bounds
	banner.pivot_offset = banner_bounds * 0.5
	_build_label(banner_title, 94, GOLD, 20)
	banner_title.text = "LEVEL UP!"
	banner_title.add_theme_color_override(&"font_shadow_color", Color(0.0, 0.0, 0.0, 0.5))
	banner_title.add_theme_constant_override(&"shadow_offset_y", 7)
	banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner_title.size = banner_bounds
	banner.add_child(banner_title)
	add_child(banner)


func _build_stats() -> void:
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.07, 0.15, 0.18, 0.86)
	plate.set_corner_radius_all(10)
	plate.set_border_width_all(2)
	plate.border_color = Color(1.0, 0.89, 0.37, 0.9)
	plate.shadow_color = Color(0.0, 0.0, 0.0, 0.3)
	plate.shadow_size = 4
	stats_panel.add_theme_stylebox_override(&"panel", plate)
	stats_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stats_panel)
	for i in STATS.size():
		var name_label := Label.new()
		var value_label := Label.new()
		_build_label(name_label, 17, CREAM, 6)
		_build_label(value_label, 34, GOLD, 8)
		name_label.text = STATS[i][0]
		name_label.position = Vector2(10.0, 6.0 + STAT_ROW * i + 11.0)
		value_label.position = Vector2(86.0, 6.0 + STAT_ROW * i)
		value_label.size = Vector2(52.0, 40.0)
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		stats_panel.add_child(name_label)
		stats_panel.add_child(value_label)
		stat_names.append(name_label)
		stat_values.append(value_label)
	stats_panel.size = Vector2(148.0, 12.0 + STAT_ROW * STATS.size())


## Lay the bar, the level number, the banner and the stats out for this screen: tall (the Short) or wide (the X cut).
func place(size: Vector2) -> void:
	layout_size = size
	var tall := size.y > size.x
	var badge_size := 48.0 if tall else 40.0
	var bar_height := 26.0 if tall else 22.0
	var left := 12.0 if tall else WIDE_BAR_AT.x
	var top := size.y * BAR_TOP if tall else WIDE_BAR_AT.y
	var bar_width := size.x - (left * 2.0 + badge_size + 8.0) if tall else 196.0
	badge.position = Vector2(left, top)
	badge.size = Vector2(badge_size, badge_size)
	bar.position = Vector2(left + badge_size + 8.0, top + (badge_size - bar_height) * 0.5)
	bar.size = Vector2(bar_width, bar_height)
	xp_tag.position = bar.position + Vector2(10.0, 4.0)
	banner_bounds = Vector2(340.0, 100.0) if tall else Vector2(200.0, 58.0)
	banner.size = banner_bounds
	banner.pivot_offset = banner_bounds * 0.5
	banner_title.size = banner_bounds
	banner_title.add_theme_font_size_override(&"font_size", 74 if tall else 44)
	banner_title.add_theme_constant_override(&"outline_size", 17 if tall else 11)
	var centre := Vector2(size.x * 0.5, size.y * BANNER_AT) if tall else Vector2(WIDE_BANNER_AT)
	banner.position = centre - banner_bounds * 0.5
	banner_start = BANNER_START_SCALE if tall else BANNER_START_SCALE_WIDE
	stats_panel.position = Vector2(8.0, size.y * STATS_AT) if tall else Vector2(WIDE_STATS_AT)
	stats_panel.scale = Vector2.ONE * (TALL_STATS_SCALE if tall else WIDE_STATS_SCALE)
	ring_material.set_shader_parameter(&"rect_size", size)
	ring_material.set_shader_parameter(&"centre", bar.position + bar.size * 0.5)


## Start again at this stage: level four, the bar part full, nothing on screen but the bar.
func reset() -> void:
	run += 1
	rng.seed = SEED
	for tween in [fill_tween, ring_tween, banner_tween, stats_tween] + side_tweens:
		if tween != null:
			tween.kill()
	side_tweens.clear()
	for orb in orbs:
		orb.queue_free()
	orbs.clear()
	for floater in floaters:
		floater.queue_free()
	floaters.clear()
	for player in [blip_player, whoosh_player, fanfare_player, tick_player]:
		player.stop()
	filling = false
	level = START_LEVEL
	carry = 0
	level_label.text = str(level)
	bar.value = START_XP
	ring_radius = 0.0
	ring_alpha = 0.0
	_show_ring()
	banner.visible = false
	banner.scale = Vector2.ONE
	banner.modulate.a = 1.0
	stats_panel.visible = false
	stats_panel.modulate.a = 1.0
	ticks = 0
	for i in STATS.size():
		stat_now[i] = STATS[i][1]
		stat_values[i].text = str(STATS[i][1])
	if layout_size != Vector2.ZERO:
		place(layout_size)


## A small pull: an orb flies from the turnip (a point on screen, in UI pixels) to the end of the bar, and the bar tops up
## when it arrives.
func add_xp(amount: int, from: Vector2) -> void:
	var orb := TextureRect.new()
	var glow := GradientTexture2D.new()
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	glow.width = 64
	glow.height = 64
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(1.0, 0.98, 0.7, 1.0), Color(1.0, 0.88, 0.3, 0.85), Color(1.0, 0.8, 0.2, 0.0)])
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	glow.gradient = gradient
	orb.texture = glow
	orb.size = Vector2(46.0, 46.0)
	orb.pivot_offset = orb.size * 0.5
	orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	orb.material = CanvasItemMaterial.new()
	(orb.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add_child(orb)
	orb.position = from - orb.size * 0.5
	orbs.append(orb)
	var label := Label.new()
	_build_label(label, 32, GOLD, 9)
	label.text = "+%d" % amount
	label.position = from + Vector2(-26.0, -48.0)
	add_child(label)
	floaters.append(label)
	var end := bar.position + Vector2(bar.size.x * minf((bar.value + amount) / float(XP_PER_LEVEL), 1.0), bar.size.y * 0.5) - orb.size * 0.5
	var start := orb.position
	var lift := Vector2(rng.randf_range(-40.0, 40.0), -rng.randf_range(30.0, 70.0))
	var id := run
	var flight := _side_tween()
	flight.tween_method(_fly_orb.bind(orb, start, end, lift), 0.0, 1.0, ORB_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	flight.tween_callback(func() -> void:
		if run != id:
			return
		orb.queue_free()
		orbs.erase(orb)
		_top_up(amount))
	var rise := _side_tween().set_parallel(true)
	rise.tween_property(label, "position:y", label.position.y - 40.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	rise.tween_property(label, "modulate:a", 0.0, 0.8).set_delay(0.35)
	rise.chain().tween_callback(func() -> void:
		if is_instance_valid(label):
			label.queue_free()
		floaters.erase(label))


## A short-lived tween that a reset cancels. It forgets itself when it finishes.
func _side_tween() -> Tween:
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	side_tweens.append(tween)
	tween.finished.connect(func() -> void: side_tweens.erase(tween))
	return tween


func _fly_orb(t: float, orb: Control, start: Vector2, end: Vector2, lift: Vector2) -> void:
	if is_instance_valid(orb):
		orb.position = start.lerp(end, t) + lift * 4.0 * t * (1.0 - t)
		orb.scale = Vector2.ONE * lerpf(1.1, 0.7, t)


func _top_up(amount: int) -> void:
	var top := _side_tween()
	top.tween_property(bar, "value", minf(bar.value + amount, float(XP_PER_LEVEL) - 1.0), TOP_UP_SECONDS)
	blip_player.pitch_scale = 1.0
	blip_player.play()


## The last pull: the bar fills to the top. This is step one: the fill is eased in, so it picks up speed as it nears the end.
func start_fill() -> void:
	fill_start = bar.value
	next_chunk = 0
	filling = true
	fill_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var fill := fill_tween.tween_property(bar, "value", float(XP_PER_LEVEL), FILL_SECONDS)
	if stage >= Stage.EASE_FILL:
		fill.set_trans(FILL_TRANS).set_ease(FILL_EASE)
	fill_tween.tween_callback(_topped_out)


func _topped_out() -> void:
	filling = false
	topped_out.emit()
	# Step two: hold. Nothing moves in the UI and nothing plays for a quarter of a second.
	if stage >= Stage.HOLD:
		var id := run
		# A timer fires on the first tick after its time has passed, and 1/60 added fifteen times lands just under a quarter of a
		# second, so ask for half a tick less to get exactly fifteen ticks.
		await get_tree().create_timer(HOLD_SECONDS - 0.5 / float(Engine.physics_ticks_per_second), false, true).timeout
		if run != id:
			return
	_level_up()


## The level goes from four to five. The plain version changes the number and carries on; each step adds its own show.
func _level_up() -> void:
	released.emit()
	level += 1
	carry = CARRY_XP
	level_label.text = str(level)
	bar.value = carry
	var linger := LINGER_SECONDS
	if stage >= Stage.RING:
		_start_ring()
	if stage >= Stage.BANNER:
		_start_banner()
	if stage >= Stage.STATS:
		linger = _start_stats()
	var id := run
	await get_tree().create_timer(linger, false, true).timeout
	if run != id:
		return
	_fade_out()
	finished.emit()


## Step three: a thin circle of light grows from the middle of the bar, wider and softer as it goes, and fades.
func _start_ring() -> void:
	whoosh_player.play()
	ring_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	ring_tween.tween_method(_set_ring, 0.0, 1.0, RING_SECONDS)
	ring_tween.tween_callback(func() -> void: _set_ring(1.0))


func _set_ring(along: float) -> void:
	ring_radius = RING_END_RADIUS * (1.0 - pow(1.0 - along, 2.0))
	ring_alpha = RING_PEAK_ALPHA * pow(1.0 - along, 1.6) * smoothstep(0.0, 0.06, along)
	_show_ring()


func _show_ring() -> void:
	var along := clampf(ring_radius / RING_END_RADIUS, 0.0, 1.0)
	ring_material.set_shader_parameter(&"radius", ring_radius)
	ring_material.set_shader_parameter(&"thickness", lerpf(RING_THICKNESS_FROM, RING_THICKNESS_TO, along))
	ring_material.set_shader_parameter(&"alpha", ring_alpha)


## Step four: the words arrive oversized and bounce down to their real size. TRANS_BACK overshoots: it dips under 1.0 and
## settles.
func _start_banner() -> void:
	banner.visible = true
	banner.scale = Vector2.ONE * banner_start
	banner.modulate.a = 0.0
	banner_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	banner_tween.tween_interval(BANNER_DELAY)
	banner_tween.tween_callback(fanfare_player.play)
	banner_tween.set_parallel(true)
	banner_tween.tween_property(banner, "scale", Vector2.ONE, BANNER_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	banner_tween.tween_property(banner, "modulate:a", 1.0, BANNER_FADE_IN)


## Step five: each stat counts up to its new value, one step at a time, with a soft tick on every step. Returns how long the
## whole level-up lingers.
func _start_stats() -> float:
	stats_panel.visible = true
	stats_panel.modulate.a = 0.0
	stats_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	stats_tween.tween_interval(STATS_PANEL_DELAY)
	stats_tween.tween_property(stats_panel, "modulate:a", 1.0, 0.15)
	var clock := STATS_PANEL_DELAY + 0.15
	for i in STATS.size():
		var from: int = STATS[i][1]
		var gain: int = STATS[i][2]
		for step in range(1, gain + 1):
			stats_tween.tween_callback(_count_stat.bind(i, from + step))
			stats_tween.tween_interval(STAT_STEP_SECONDS)
		stats_tween.tween_interval(STAT_GAP_SECONDS)
		clock += STAT_STEP_SECONDS * float(gain) + STAT_GAP_SECONDS
	return clock + LINGER_SECONDS


func _count_stat(i: int, value: int) -> void:
	if value == stat_now[i]:
		return
	stat_now[i] = value
	stat_values[i].text = str(value)
	ticks += 1
	tick_player.play()
	stat_ticked.emit(i, value)


func _fade_out() -> void:
	var out := _side_tween().set_parallel(true)
	out.tween_property(banner, "modulate:a", 0.0, FADE_OUT_SECONDS)
	out.tween_property(stats_panel, "modulate:a", 0.0, FADE_OUT_SECONDS)
