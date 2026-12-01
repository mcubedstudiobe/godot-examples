class_name Counter
extends Control
## The combo counter, and the whole lesson. A number counts every hit. Press 0 for the plain counter, then 1 to 4
## to add each step on top of the one before. Every knob is a named constant here, and the randomness is seeded, so
## a run is the same every time.
##
##   step 1  the Label's scale and colour, and the hit sound's pitch_scale, follow the count
##   step 2  above a count, the Label jitters a pixel or two every frame
##   step 3  a ProgressBar fuse under the number burns down and every hit tops it up
##   step 4  when the fuse runs out, the number breaks apart, falls off the screen, and a low note plays

enum Stage { PLAIN, FOLLOW_COUNT, JITTER, FUSE, BREAK }

## Every hit, with what the counter did with it: the count, the label's scale and colour, the sound's pitch.
signal counted(count: int, label_scale: float, colour: Color, pitch: float)
## The fuse ran out at this count.
signal expired(count: int)
## The number broke into shards.
signal broke(count: int)

const HIT := preload("res://sounds/hit.wav")
const NOTE := preload("res://sounds/break_note.wav")
const CRUMBLE := preload("res://sounds/crumble.wav")
const FONT := preload("res://fonts/LilitaOne-Regular.ttf")
const SHARD_SHADER := preload("res://shard.gdshader")

const SEED := 20261201
## The UI is drawn on a small canvas (the project's base size) and scaled up, so a UI pixel is a big pixel.
const FONT_SIZE := 120
const LABEL_BOX := Vector2(290.0, 150.0)
const NUMBER_OUTLINE := 10
## Half the height of a digit, as a share of the font size: where the tag and the fuse sit around the number.
const GLYPH_HALF_HEIGHT := 0.37
## The plain counter: a small white number, no scale, no colour, no pitch.
const PLAIN_FONT_SIZE := 22
const PLAIN_COLOUR := Color(1.0, 1.0, 1.0)
## Step one: the count that counts as "full", the label's scale at hit one and at that count, how long it takes to
## grow to a new scale, the colours it runs through, and how many semitones the hit sound climbs by that count.
const COUNT_AT_MAX := 20
const SCALE_AT_ONE := 0.5
const SCALE_AT_MAX := 1.0
const SCALE_SECONDS := 0.09
const COLOURS := [Color("#ffffff"), Color("#ffe44d"), Color("#ff9d2e"), Color("#ff3d5a")]
const PITCH_SEMITONES_AT_MAX := 7.0
const HIT_VOLUME_DB := -3.0
## Step two: from this count on, every frame the label moves this many pixels in a random direction.
const JITTER_FROM_COUNT := 10
const JITTER_PIXELS := 2.0
## Step three: the fuse burns down this much of the bar each second, and every hit tops it up by this much.
const FUSE_DRAIN_PER_SECOND := 0.42
const FUSE_TOP_UP := 0.5
const FUSE_SIZE := Vector2(170.0, 7.0)
const FRESH_FUSE := 1.0 - FUSE_TOP_UP
const FUSE_GAP := 8.0
## Step four: the shards. First the number splits where it stands (the pieces ease apart, with a bright flash, for
## SPLIT_SECONDS), then they are thrown off to the right, away from both faces, and fall under gravity. Speeds are in
## UI pixels per second.
const SHARD_COUNT := 6
const SPLIT_SECONDS := 0.14
const SPLIT_DRIFT_SPEED := 70.0
const SPLIT_FLASH := 1.9
const SHARD_SIDE_SPEED := 340.0
const SHARD_KICK_UP := 110.0
const GRAVITY := 1000.0
const SHARD_SPIN := 5.0
const NOTE_VOLUME_DB := -6.0
const CRUMBLE_VOLUME_DB := -14.0

@export var stage: Stage = Stage.BREAK

var count := 0
var rng := RandomNumberGenerator.new()
var centre := Vector2(540.0, 400.0)
var label := Label.new()
var tag := Label.new()
var fuse := ProgressBar.new()
var shards: Array[Label] = []
var shard_velocity: Array[Vector2] = []
var shard_spin: Array[float] = []
var shard_drift: Array[Vector2] = []
var split_left := 0.0
var hit_player := AudioStreamPlayer.new()
var note_player := AudioStreamPlayer.new()
var crumble_player := AudioStreamPlayer.new()
var scale_tween: Tween


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_label()
	_build_fuse()
	for player in [hit_player, note_player, crumble_player]:
		add_child(player)
	hit_player.stream = HIT
	hit_player.volume_db = HIT_VOLUME_DB
	note_player.stream = NOTE
	note_player.volume_db = NOTE_VOLUME_DB
	crumble_player.stream = CRUMBLE
	crumble_player.volume_db = CRUMBLE_VOLUME_DB
	reset()


func _build_label() -> void:
	label.size = LABEL_BOX
	label.pivot_offset = LABEL_BOX * 0.5
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override(&"font", FONT)
	label.add_theme_color_override(&"font_outline_color", Color("#1c0f33"))
	label.add_theme_color_override(&"font_shadow_color", Color(0.0, 0.0, 0.0, 0.45))
	label.add_theme_constant_override(&"shadow_offset_x", 0)
	label.add_theme_constant_override(&"shadow_offset_y", 4)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	tag.text = "HITS"
	tag.add_theme_font_override(&"font", FONT)
	tag.add_theme_font_size_override(&"font_size", 15)
	tag.add_theme_color_override(&"font_color", Color("#ffe9b8"))
	tag.add_theme_color_override(&"font_outline_color", Color("#1c0f33"))
	tag.add_theme_constant_override(&"outline_size", 4)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tag)


func _build_fuse() -> void:
	fuse.max_value = 1.0
	fuse.step = 0.0
	fuse.show_percentage = false
	fuse.custom_minimum_size = FUSE_SIZE
	fuse.size = FUSE_SIZE
	fuse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.11, 0.06, 0.2, 0.85)
	track.set_corner_radius_all(4)
	track.set_border_width_all(2)
	track.border_color = Color("#1c0f33")
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#ff9d2e")
	fill.set_corner_radius_all(4)
	fuse.add_theme_stylebox_override(&"background", track)
	fuse.add_theme_stylebox_override(&"fill", fill)
	add_child(fuse)


## Start again at this stage: no hits, no shards.
func reset() -> void:
	count = 0
	rng.seed = SEED
	for shard in shards:
		shard.queue_free()
	shards.clear()
	shard_velocity.clear()
	shard_spin.clear()
	shard_drift.clear()
	split_left = 0.0
	if scale_tween != null:
		scale_tween.kill()
	fuse.value = FRESH_FUSE
	_show_count()


## Where the middle of the number sits on screen, in pixels.
func place(at: Vector2) -> void:
	centre = at
	_layout()


## The boxer's glove has landed: count it, and let the count drive everything this stage switches on.
func count_hit() -> void:
	count += 1
	if stage >= Stage.FUSE:
		# Every hit tops the fuse up, and a fresh combo starts one top-up short of full, so its first hit lights it full.
		fuse.value = minf(fuse.value + FUSE_TOP_UP, 1.0)
	_show_count()
	var follows := stage >= Stage.FOLLOW_COUNT
	var pitch := _pitch_for(count) if follows else 1.0
	hit_player.pitch_scale = pitch
	hit_player.play()
	counted.emit(count, _scale_for(count) if follows else 1.0, _colour_for(count) if follows else PLAIN_COLOUR, pitch)


## How far along the count is, 0 at the first hit and 1 at COUNT_AT_MAX.
func _progress() -> float:
	return clampf(float(count - 1) / float(COUNT_AT_MAX - 1), 0.0, 1.0)


func _scale_for(hits: int) -> float:
	return lerpf(SCALE_AT_ONE, SCALE_AT_MAX, clampf(float(hits - 1) / float(COUNT_AT_MAX - 1), 0.0, 1.0))


func _colour_for(hits: int) -> Color:
	var along := clampf(float(hits - 1) / float(COUNT_AT_MAX - 1), 0.0, 1.0) * (COLOURS.size() - 1)
	var i := mini(int(along), COLOURS.size() - 2)
	return (COLOURS[i] as Color).lerp(COLOURS[i + 1], along - float(i))


## The hit sound climbs PITCH_SEMITONES_AT_MAX semitones by the top of the count: a pitch_scale of 2^(n/12).
func _pitch_for(hits: int) -> float:
	var semitones := PITCH_SEMITONES_AT_MAX * clampf(float(hits - 1) / float(COUNT_AT_MAX - 1), 0.0, 1.0)
	return pow(2.0, semitones / 12.0)


## Show the count the way this stage dresses it.
func _show_count() -> void:
	label.visible = count > 0
	label.text = str(count)
	tag.visible = count > 0
	fuse.visible = stage >= Stage.FUSE and count > 0
	if stage < Stage.FOLLOW_COUNT:
		label.add_theme_font_size_override(&"font_size", PLAIN_FONT_SIZE)
		label.add_theme_constant_override(&"outline_size", 4)
		label.add_theme_color_override(&"font_color", PLAIN_COLOUR)
		label.scale = Vector2.ONE
	else:
		label.add_theme_font_size_override(&"font_size", FONT_SIZE)
		label.add_theme_constant_override(&"outline_size", NUMBER_OUTLINE)
		# Step one: the colour and the scale follow the count.
		var colour := _colour_for(count)
		label.add_theme_color_override(&"font_color", colour)
		var target := Vector2.ONE * _scale_for(maxi(count, 1))
		if scale_tween != null:
			scale_tween.kill()
		if count <= 1:
			label.scale = target
		else:
			scale_tween = create_tween()
			scale_tween.tween_property(label, "scale", target, SCALE_SECONDS)
	_layout()


func _process(delta: float) -> void:
	_drain_fuse(delta)
	_jitter()
	_fall_shards(delta)
	_layout()


## Step three: the fuse burns down every frame; when it is empty the combo is over.
func _drain_fuse(delta: float) -> void:
	if stage < Stage.FUSE or count == 0:
		return
	fuse.value -= FUSE_DRAIN_PER_SECOND * delta
	if fuse.value <= 0.0:
		_expire()


var jitter := Vector2.ZERO


## Step two: once the count is high, the label moves a pixel or two every frame, like it is under strain.
func _jitter() -> void:
	if stage >= Stage.JITTER and count >= JITTER_FROM_COUNT and label.visible:
		jitter = Vector2(rng.randf_range(-JITTER_PIXELS, JITTER_PIXELS), rng.randf_range(-JITTER_PIXELS, JITTER_PIXELS))
	else:
		jitter = Vector2.ZERO


func _layout() -> void:
	label.position = centre - LABEL_BOX * 0.5 + jitter
	var font_size := PLAIN_FONT_SIZE if stage < Stage.FOLLOW_COUNT else FONT_SIZE
	var half_height := float(font_size) * GLYPH_HALF_HEIGHT * label.scale.y
	tag.size = tag.get_minimum_size()
	tag.position = centre - Vector2(tag.size.x * 0.5, half_height + tag.size.y + 3.0)
	fuse.position = centre + Vector2(-FUSE_SIZE.x * 0.5, half_height + FUSE_GAP)


## The fuse is out. Without step four the combo just ends; with it, the number breaks.
func _expire() -> void:
	var hits := count
	expired.emit(hits)
	if stage >= Stage.BREAK:
		_break(hits)
	count = 0
	fuse.value = FRESH_FUSE
	_show_count()


## Step four: copy the Label into SHARD_COUNT pieces, each keeping only its own jagged part, and let them fall.
func _break(hits: int) -> void:
	var glyphs := FONT.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE)
	var seeds := PackedVector2Array()
	var cells := Vector2i(3, 2)
	var area := Rect2(LABEL_BOX * 0.5 - glyphs * 0.5, glyphs)
	for y in cells.y:
		for x in cells.x:
			var cell := Vector2((float(x) + rng.randf_range(0.2, 0.8)) / cells.x, (float(y) + rng.randf_range(0.2, 0.8)) / cells.y)
			seeds.append(area.position + area.size * cell)
	for i in SHARD_COUNT:
		var piece := label.duplicate() as Label
		var shader_material := ShaderMaterial.new()
		shader_material.shader = SHARD_SHADER
		shader_material.set_shader_parameter(&"seeds", seeds)
		shader_material.set_shader_parameter(&"index", i)
		piece.material = shader_material
		piece.pivot_offset = seeds[i]
		piece.visible = true
		add_child(piece)
		shards.append(piece)
		var outward := (seeds[i] - LABEL_BOX * 0.5).normalized()
		shard_drift.append(outward * SPLIT_DRIFT_SPEED)
		piece.modulate = Color(SPLIT_FLASH, SPLIT_FLASH, SPLIT_FLASH)
		# Thrown to the right, so the pieces never fall over a face: faster the further left they start.
		shard_velocity.append(Vector2(SHARD_SIDE_SPEED * rng.randf_range(0.9, 1.3) + outward.x * 60.0, -SHARD_KICK_UP * rng.randf_range(0.5, 1.0)))
		shard_spin.append(rng.randf_range(-SHARD_SPIN, SHARD_SPIN))
	split_left = SPLIT_SECONDS
	note_player.play()
	crumble_player.play()
	broke.emit(hits)


## The shards: first they ease apart where the number stood, then they are thrown off to the right and fall; each is
## freed once it is off the screen.
func _fall_shards(delta: float) -> void:
	var splitting := split_left > 0.0
	split_left -= delta
	var screen := get_viewport_rect().size
	for i in range(shards.size() - 1, -1, -1):
		var piece := shards[i]
		if splitting:
			piece.position += shard_drift[i] * delta
			var flash := 1.0 + (SPLIT_FLASH - 1.0) * clampf(split_left / SPLIT_SECONDS, 0.0, 1.0)
			piece.modulate = Color(flash, flash, flash)
			continue
		piece.modulate = Color.WHITE
		shard_velocity[i].y += GRAVITY * delta
		piece.position += shard_velocity[i] * delta
		piece.rotation += shard_spin[i] * delta
		if piece.position.y > screen.y + LABEL_BOX.y or piece.position.x > screen.x + LABEL_BOX.x:
			piece.queue_free()
			shards.remove_at(i)
			shard_velocity.remove_at(i)
			shard_spin.remove_at(i)
			shard_drift.remove_at(i)
