class_name Forest
extends Node3D
## An autumn forest floor seen side-on. A plush hops along the course (A and D walk, Space jumps) and small plush enemies in
## pinecone helmets waddle back and forth. Press 0 for the plain version, where any touch makes an enemy vanish, then 1 to 5 to
## turn on each step of stomp.gd, each one on top of the one before.
##
## This file is the forest: the plush, the enemies, the camera, the interface and the input. The lesson is in stomp.gd.

const KEY_STEPS := {KEY_0: 0, KEY_1: 1, KEY_2: 2, KEY_3: 3, KEY_4: 4, KEY_5: 5}
const STEP_NAMES := [
	"the plain version: any touch makes an enemy vanish, and nothing else happens",
	"step 1: only a landing from above counts as a stomp; any other touch hurts you",
	"step 2: a stomped enemy is flattened wide and short, wobbles, and pops back up",
	"step 3: everything is held for a few frames so the squish is seen",
	"step 4: after the hold you are thrown upward, higher while jump is held",
	"step 5: each stomp before you touch the ground scores more and plays its note one step higher",
]
const SEED := 20261201
const DYE_AMOUNT := 0.85

## The camera: the point it looks at follows the plush along the course (`reach` is how far ahead of it, the way it faces, the point
## leads), and the camera sits `offset` from that point. Two set-ups, a wide one for a landscape screen and a tall one for a
## portrait screen.
##
## Up and down it follows with a dead zone: the camera stays at its resting height while the plush hops about, and rises only when
## the top of the plush's head would climb above `head_limit` (a share of the screen's height, kept clear of the heading the video
## puts there). It looks a little ahead of where the plush will be, so it starts to rise before the head gets there, and it settles
## back slowly once the plush is down again. The resting height `look_y` is what puts the ground line clear of the captions.
const RIGS := {
	"wide": {"offset": Vector3(0.0, 0.9, 9.8), "look_y": 0.35, "fov": 34.0, "keep_width": false, "reach": 1.5, "head_limit": 0.215},
	"tall": {"offset": Vector3(0.0, 0.8, 6.25), "look_y": 0.5, "fov": 38.0, "keep_width": true, "reach": 0.9, "head_limit": 0.2},
}
## The top of the plush's head above its feet, the point the follow keeps clear of the limit.
const HEAD_TOP := 1.95
## How far ahead (seconds) the camera looks at where the head is going, how fast it settles back, and the dead band (a share of
## the screen's height) between the limit and where it starts to settle.
const RISE_LOOKAHEAD := 0.14
const SETTLE_RATE := 2.2
const SETTLE_BAND := 0.12

var scenery := Scenery.new()
var hero := Hero.new()
var foes: Array[Foe] = []
var stomp := Stomp.new()
var hud := Hud.new()
var camera := Camera3D.new()
var guide := Label.new()
var start_index := 0
var rng := RandomNumberGenerator.new()
## The camera the next reset uses: a rig, or the capture driver's own values.
var cam_offset := Vector3(0.0, 1.0, 7.4)
var cam_look_y := 1.25
var cam_fov := 34.0
var cam_keep_width := false
var cam_reach := 1.5
var cam_follow := 7.0
var cam_head_limit := 0.215
var cam_override := false
var support_y := 0.0
var look_at_x := 0.0
var look_at_y := 1.25
var facing := 1.0
## The capture driver may place the score plate itself (UI pixels); (-1, -1) leaves it to `_place_hud`.
var plate_override := Vector2(-1.0, -1.0)


func _ready() -> void:
	add_child(scenery)
	scenery.build()
	var world := Node3D.new()
	add_child(world)
	Course.build_colliders(world)
	stomp.hero = hero
	hero.stomp = stomp
	add_child(stomp)
	for i in Course.FOES.size():
		var spec: Dictionary = Course.FOES[i]
		var foe := Foe.new().setup(i, Vector3(spec["x"], spec["y"], 0.0), spec["range"], spec["dir"], Color(spec["dye"]))
		foe.stomp = stomp
		add_child(foe)
		foes.append(foe)
	add_child(hero)
	add_child(camera)
	camera.current = true
	var attributes := CameraAttributesPractical.new()
	attributes.dof_blur_far_enabled = true
	attributes.dof_blur_far_distance = 9.0
	attributes.dof_blur_far_transition = 8.0
	attributes.dof_blur_amount = 0.07
	camera.attributes = attributes
	var ui := CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	hud.camera = camera
	ui.add_child(hud)
	ui.add_child(guide)
	_add_guide()
	stomp.scored.connect(_on_scored)
	reset()


## Start the course again at the current step: everyone back where they began, nothing remembered.
func reset() -> void:
	rng.seed = SEED
	stomp.reset()
	hud.reset()
	# The plush first, so no enemy is put back beside the place the plush was standing.
	var spot: StringName = Course.START_ORDER[start_index]
	hero.respawn(Course.STARTS[spot])
	for foe in foes:
		foe.reset()
	_pick_camera()
	facing = 1.0
	look_at_x = hero.position.x + cam_reach
	support_y = hero.position.y
	look_at_y = cam_look_y + support_y * 0.8
	_place_camera()
	_place_hud()
	guide.text = "A / D walk    Space jump    0 to 5 add a step    Tab next spot    R reset    H hide this\nstep %d  ·  %s" % [stomp.step, STEP_NAMES[stomp.step]]


func _pick_camera() -> void:
	if cam_override:
		return
	var size := get_viewport().get_visible_rect().size
	var rig: Dictionary = RIGS["tall"] if size.y > size.x else RIGS["wide"]
	cam_offset = rig["offset"]
	cam_look_y = rig["look_y"]
	cam_fov = rig["fov"]
	cam_keep_width = rig["keep_width"]
	cam_reach = rig["reach"]
	cam_head_limit = rig["head_limit"]


func _place_camera() -> void:
	var look := Vector3(look_at_x, look_at_y, 0.0)
	camera.global_position = look + cam_offset
	camera.look_at(look, Vector3.UP)
	camera.fov = cam_fov
	camera.keep_aspect = Camera3D.KEEP_WIDTH if cam_keep_width else Camera3D.KEEP_HEIGHT


## Lay the interface out for this screen. On a wide screen the score sits small in the top-left corner; on a tall screen it sits
## under the top band the video puts its heading in, with the middle left to the course and the bottom band to the captions.
func _place_hud() -> void:
	var size := get_viewport().get_visible_rect().size
	hud.plate_scale = 0.8
	if size.y > size.x:
		hud.plate_at = Vector2(size.x - Hud.PLATE_SIZE.x * hud.plate_scale - 8.0, size.y * 0.2)
	else:
		hud.plate_at = Vector2(8.0, size.y * 0.2)
	if plate_override.x >= 0.0:
		hud.plate_at = plate_override


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if KEY_STEPS.has(key.keycode):
		stomp.step = KEY_STEPS[key.keycode]
		reset()
	elif key.keycode == KEY_R:
		reset()
	elif key.keycode == KEY_TAB:
		start_index = (start_index + 1) % Course.START_ORDER.size()
		reset()
	elif key.keycode == KEY_H:
		guide.visible = not guide.visible


func _process(delta: float) -> void:
	# The look point follows the plush along the course, leading it a little in the way it faces. The frame's own delta is used,
	# so a game held for a few frames holds the camera too.
	if absf(hero.velocity.x) > 0.3:
		facing = signf(hero.velocity.x)
	var ahead := hero.position.x + cam_reach * facing
	look_at_x = lerpf(look_at_x, ahead, 1.0 - exp(-cam_follow * delta))
	if hero.on_world:
		support_y = lerpf(support_y, hero.position.y, 1.0 - exp(-4.0 * delta))
	_follow_height(delta)
	_place_camera()


## The dead-zone follow up and down, see RIGS: rise only as far as it takes to keep the head under the limit, settle back after.
func _follow_height(delta: float) -> void:
	_place_camera()
	var rest := cam_look_y + support_y * 0.8
	var size := get_viewport().get_visible_rect().size
	var top := hero.position + Vector3(0.0, HEAD_TOP, 0.0)
	top.y += hero.velocity.y * RISE_LOOKAHEAD - 0.5 * Hero.GRAVITY * RISE_LOOKAHEAD * RISE_LOOKAHEAD
	var screen_y := camera.unproject_position(top).y
	var limit := cam_head_limit * size.y
	if screen_y < limit:
		var per_metre := absf(camera.unproject_position(top - Vector3(0.0, 1.0, 0.0)).y - screen_y)
		look_at_y += (limit - screen_y) / maxf(per_metre, 1.0)
	elif screen_y > limit + SETTLE_BAND * size.y:
		look_at_y = lerpf(look_at_y, rest, 1.0 - exp(-SETTLE_RATE * delta))


func _on_scored(points: int, chain: int, at: Vector3) -> void:
	# The popup trails the enemy on the side the plush came from.
	hud.score(points, chain, at, -facing)


func _add_guide() -> void:
	guide.position = Vector2(8.0, 5.0)
	guide.add_theme_font_size_override(&"font_size", 8)
	guide.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	guide.add_theme_constant_override(&"outline_size", 3)
