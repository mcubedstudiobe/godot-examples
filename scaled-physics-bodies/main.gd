class_name Main
extends Node3D
## A county fair's giant-vegetable show. A plush farmer pushes a giant pumpkin down a wooden ramp toward the weighing scale, and a plush judge with a
## clipboard hops out of the way. Press Space (or P) to push the next pumpkin, and 0 to 4 to pick the stage: 0 is the mistake (the body squashed with the
## scale tool, so Jolt forces its sphere to an even scale and the pumpkin hovers and rolls like a ball), and each of 1 to 4 adds one step of the fix. O draws the
## collider outline. R starts again at the current stage.
##
## This file is the fair: the camera, the keys, and wiring the plushes, the pumpkin and the sounds together. The lesson is in pumpkin.gd.

const KEY_STAGES := {KEY_0: 0, KEY_1: 1, KEY_2: 2, KEY_3: 3, KEY_4: 4}
const STAGE_NAMES := [
	"the mistake: the body is squashed with the scale tool, and Jolt turns its uneven scale into an even one",
	"step 1: the RigidBody3D stays at scale one",
	"step 2: the mesh inside it carries PUMPKIN_SCALE",
	"step 3: the collision shape is sized directly from the scaled points",
	"step 4: a slice that breaks off gets a clean rotation, with its scale on its own mesh",
]
## The camera, once for a tall window (a phone) and once for a wide one. `fov` is the horizontal field of view when the window is tall and the vertical one
## when it is wide. The camera follows the pumpkin along the lane, between `follow` (its limits in x), and looks a little down at it.
const RIGS := {
	"tall": {"position": Vector3(0.0, 3.5, 3.8), "look": Vector3(0.2, 1.4, 0.0), "fov": 40.0, "keep_width": true, "follow": Vector2(-3.0, 4.0), "lead": 0.7},
	"wide": {"position": Vector3(0.0, 1.7, 5.2), "look": Vector3(0.2, 1.3, 0.0), "fov": 42.0, "keep_width": false, "follow": Vector2(-1.0, 3.4), "lead": 0.0},
}
const FOLLOW_RATE := 2.6
## Where the farmer and the judge stand.
const PUMPKIN_START_X := -1.6
const FARMER_BEHIND := 0.8
const JUDGE_AT := Vector3(3.05, Fair.DECK_TOP, 0.15)
## How long to wait, in real time, between silencing the sounds and quitting.
const CLOSE_WAIT_MSEC := 300
const ROLL_SOUND := preload("res://sounds/roll_loop.wav")
const THUD_SOUND := preload("res://sounds/pumpkin_thud.wav")
const CRACK_SOUND := preload("res://sounds/pumpkin_crack.wav")
const HOP_SOUND := preload("res://sounds/hop.wav")
const DING_SOUND := preload("res://sounds/ding.wav")
## How hard a pumpkin must hit something, in metres per second lost in one tick, to thud, and the quietest and loudest thud in decibels.
const THUD_MIN_SPEED := 0.7
const THUD_DB := Vector2(-16.0, -4.0)
const THUD_GAP_SECONDS := 0.3

@export var stage := 0

var fair := Fair.new()
var farmer: Farmer
var judge: Judge
var camera := Camera3D.new()
var guide := Label.new()
var rig := "tall"
var cam_x := 0.0
var label_done := false
var outlines_on := false
var fit := Pumpkin.FIT
var pumpkin: Pumpkin
var pumpkins: Array[Pumpkin] = []
var outlines: Array[ColliderOutline] = []
var roll_player := AudioStreamPlayer3D.new()
var hop_player := AudioStreamPlayer3D.new()
var ding_player := AudioStreamPlayer3D.new()
var rung := false
var thud_player := AudioStreamPlayer3D.new()
var crack_player := AudioStreamPlayer3D.new()
var thud_cool := 0.0


func _ready() -> void:
	get_tree().auto_accept_quit = false
	# After the plushes and the pumpkins have taken their steps in a tick, so anything that reads them sees what they just did.
	process_priority = 10
	add_child(fair)
	fair.build()
	farmer = preload("res://farmer.tscn").instantiate()
	farmer.rotation_degrees.y = Farmer.TURN
	add_child(farmer)
	judge = preload("res://judge.tscn").instantiate()
	judge.position = JUDGE_AT
	judge.rotation_degrees.y = Judge.TURN
	add_child(judge)
	judge.remember_place()
	var size := get_viewport().get_visible_rect().size
	rig = "wide" if size.x >= size.y else "tall"
	add_child(camera)
	camera.current = true
	camera.keep_aspect = Camera3D.KEEP_WIDTH if RIGS[rig]["keep_width"] else Camera3D.KEEP_HEIGHT
	camera.fov = RIGS[rig]["fov"]
	for player: AudioStreamPlayer3D in [hop_player, ding_player, thud_player, crack_player]:
		player.max_distance = 30.0
		add_child(player)
	hop_player.stream = HOP_SOUND
	hop_player.volume_db = -6.0
	ding_player.stream = DING_SOUND
	thud_player.stream = THUD_SOUND
	crack_player.stream = CRACK_SOUND
	crack_player.volume_db = -6.0
	ding_player.volume_db = -8.0
	roll_player.stream = _loop(ROLL_SOUND)
	roll_player.volume_db = -80.0
	roll_player.max_distance = 30.0
	add_child(roll_player)
	_guide()
	reset()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		OS.delay_msec(CLOSE_WAIT_MSEC)
		get_tree().quit()


func _guide() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	guide.position = Vector2(12.0, 8.0)
	guide.add_theme_font_size_override(&"font_size", 9)
	guide.add_theme_color_override(&"font_outline_color", Color.BLACK)
	guide.add_theme_constant_override(&"outline_size", 4)
	layer.add_child(guide)


## Start again at this stage: a new pumpkin on the pad, the farmer behind it, the judge back on the deck, the needle at zero.
func reset() -> void:
	for node in get_tree().get_nodes_in_group(Pumpkin.GROUP):
		node.queue_free()
	for outline in outlines:
		outline.queue_free()
	outlines.clear()
	pumpkins.clear()
	pumpkin = Pumpkin.make(stage, fit)
	# The body starts a little above the pad so it falls onto it and settles before anyone pushes it.
	pumpkin.position = Vector3(PUMPKIN_START_X, Fair.PAD_TOP + 0.02, 0.0)
	add_child(pumpkin)
	pumpkin.position.y = Fair.PAD_TOP + pumpkin.rest_height() + 0.005
	pumpkin.sliced.connect(_on_sliced)
	pumpkins.append(pumpkin)
	_outline_for(pumpkin)
	farmer.position = Vector3(PUMPKIN_START_X - pumpkin.rim_reach() - FARMER_BEHIND, Fair.PAD_TOP, 0.0)
	farmer.hold(pumpkin)
	judge.reset_pose()
	fair.scale_dial.reset()
	rung = false
	cam_x = _focus_x()
	apply_camera()
	_guide_text()


func _outline_for(body: RigidBody3D) -> void:
	var outline := ColliderOutline.new()
	add_child(outline)
	var shape_node: CollisionShape3D = null
	for child in body.get_children():
		if child is CollisionShape3D:
			shape_node = child
	# A sphere on a scaled body is drawn at the shape's radius times the average of the body's three scale axes, which is what Jolt makes of it.
	var factor := (body.scale.x + body.scale.y + body.scale.z) / 3.0
	outline.build(body, shape_node.shape, factor, shape_node.position * factor)
	outline.show_outline(outlines_on)
	outline.label(outlines_on and not label_done)
	outlines.append(outline)


func _on_sliced(slice: RigidBody3D) -> void:
	_outline_for(slice)
	crack_player.global_position = slice.global_position
	crack_player.play()


func _guide_text() -> void:
	guide.text = "Space or P: push the pumpkin    0 to 4: the mistake, then each step    O: collider outline    B: hull or box    R: start again    H: hide this\nstage %d  ·  %s" % [stage, STAGE_NAMES[stage]]


func apply_camera() -> void:
	var set: Dictionary = RIGS[rig]
	camera.global_position = Vector3(cam_x, 0.0, 0.0) + (set["position"] as Vector3)
	camera.look_at(Vector3(cam_x, 0.0, 0.0) + (set["look"] as Vector3), Vector3.UP)
	camera.fov = set["fov"]


## Where along the lane the camera should be: with the pumpkin, inside the rig's limits.
func _focus_x() -> float:
	var limits: Vector2 = RIGS[rig]["follow"]
	var x := limits.x
	if is_instance_valid(pumpkin):
		x = pumpkin.global_position.x
		# While the pumpkin is still on the pad the camera holds back so the farmer stays in the picture; the lead is gone once the pumpkin is rolling.
		x -= float(RIGS[rig]["lead"]) * clampf((-0.4 - x) / 1.2, 0.0, 1.0)
	return clampf(x, limits.x, limits.y)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if KEY_STAGES.has(key.keycode):
		stage = KEY_STAGES[key.keycode]
		_guide_text()
	elif key.keycode == KEY_R:
		reset()
	elif key.keycode == KEY_H:
		guide.visible = not guide.visible
	elif key.keycode == KEY_B:
		fit = Pumpkin.Fit.BOX if fit == Pumpkin.Fit.CONVEX else Pumpkin.Fit.CONVEX
		reset()
	elif event.is_action_pressed(&"outlines"):
		outlines_on = not outlines_on
		# The first outline of the run carries the small "collider" label; once it has been switched off the label is not shown again.
		var first := not label_done
		if not outlines_on:
			label_done = true
		for outline in outlines:
			outline.show_outline(outlines_on)
			outline.label(outlines_on and first)
	elif event.is_action_pressed(&"push"):
		farmer.push()


func _physics_process(delta: float) -> void:
	farmer.step(delta)
	judge.step(delta, _gap_to_judge())
	if judge.hopping and judge.hop_clock <= delta * 1.5:
		hop_player.global_position = judge.global_position
		hop_player.play()
	_sounds()


func _process(delta: float) -> void:
	cam_x = lerpf(cam_x, _focus_x(), 1.0 - exp(-FOLLOW_RATE * delta))
	apply_camera()


## How far the nearest pumpkin is from the judge along the lane, positive while it is on its way.
func _gap_to_judge() -> float:
	return judge.start_position.x - pumpkin.global_position.x if is_instance_valid(pumpkin) else 99.0


func _loop(wav: AudioStreamWAV) -> AudioStreamWAV:
	var copy: AudioStreamWAV = wav.duplicate()
	copy.loop_mode = AudioStreamWAV.LOOP_FORWARD
	copy.loop_begin = 0
	copy.loop_end = int(wav.get_length() * wav.mix_rate)
	return copy


func _sounds() -> void:
	if not is_instance_valid(pumpkin):
		return
	var speed := pumpkin.linear_velocity.length()
	var grounded := pumpkin.get_contact_count() > 0
	var level := clampf(speed / 3.5, 0.0, 1.0)
	roll_player.global_position = pumpkin.global_position
	if not roll_player.playing:
		roll_player.play()
	roll_player.volume_db = linear_to_db(maxf(level * level, 0.0001)) - 14.0 if grounded and speed > 0.3 else -80.0
	roll_player.pitch_scale = 0.85 + 0.35 * level
	thud_cool = maxf(thud_cool - get_physics_process_delta_time(), 0.0)
	if pumpkin.hit_speed > THUD_MIN_SPEED and thud_cool <= 0.0:
		thud_cool = THUD_GAP_SECONDS
		thud_player.global_position = pumpkin.global_position
		thud_player.volume_db = lerpf(THUD_DB.x, THUD_DB.y, clampf((pumpkin.hit_speed - THUD_MIN_SPEED) / 2.5, 0.0, 1.0))
		thud_player.play()
	if fair.scale_dial.weight > 1.0 and not rung:
		rung = true
		ding_player.global_position = fair.scale_dial.global_position
		ding_player.play()
