class_name ArcheryRange
extends Node3D
## A summer-camp archery range by a lake. A plush archer shoots foam-tipped arrows at a painted target; a nervous plush peeks out
## from behind the hay bales and ducks back whenever the draw tightens. Press 0 for the plain version, where a click fires an arrow
## at one fixed speed, then 1 to 4 to add each step of draw.gd on top of the one before. Hold the left mouse button (or Space) to
## draw, and let go to shoot.
##
## This file is the range: the camera, the input, the arrows and the two plushes. The lesson is in draw.gd.

const ARCHER_SCENE := preload("res://archer.tscn")
const PEEKER_SCENE := preload("res://peeker.tscn")
const THUNK := preload("res://sounds/thunk.wav")
const KEY_STAGES := {KEY_0: 0, KEY_1: 1, KEY_2: 2, KEY_3: 3, KEY_4: 4}
const STAGE_NAMES := [
	"the plain version: every click fires an arrow at one fixed speed",
	"step 1: holding the button raises one draw value from 0 to 1, and the meter and the string follow it",
	"step 2: the field of view narrows a few degrees with the draw, so the target fills more of the screen",
	"step 3: a wooden groan loops while you hold, and its pitch and volume follow the draw",
	"step 4: a hit-stop and a camera kick on release, and the arrow leaves faster the longer you held",
]
## Where the archer stands: at the shooting line, with the target several metres down the range.
const ARCHER_X := 0.0
## A small trim on the aim point, so a full draw lands in the middle of the yellow (the arrow's own length and the board's depth
## shift where it stops).
## Where the archer looks: a point on the camera side of the range.
const AUDIENCE := Vector3(-3.3, 1.2, 2.7)
const AIM_TRIM := Vector3(0.0, 0.07, 0.08)
const SEED := 20261201
## How many arrows there are to shoot, and how many may stay stuck in the target before the oldest one shrinks away.
const POOL := 8
const MAX_STUCK := 6
const RETIRE_SECONDS := 0.3
## The peeker ducks once the draw passes this, and creeps out this long after an arrow lands.
const DUCK_AT := 0.3
const PEEK_AGAIN_SECONDS := 0.9
const THUNK_DB := -5.0
## The cameras: one for a tall window (the Short) and one for a wide one (X). `fov` is the horizontal field of view when
## the window is tall (the camera keeps the width) and the vertical one when it is wide.
const RIGS := {
	"tall": {"position": Vector3(-2.5, 1.1, 1.8), "look": Vector3(1.4, 0.7, 0.0), "fov": 56.0, "keep_width": true,
		"meter": Vector2(250.0, 198.0)},
	"wide": {"position": Vector3(-4.2, 1.3, 3.7), "look": Vector3(1.5, 0.7, 0.0), "fov": 36.0, "keep_width": false,
		"meter": Vector2(375.0, 190.0)},
}

@export var stage: Draw.Step = Draw.Step.RELEASE

var scenery := Scenery.new()
var archer: Archer
var peeker: Peeker
var lesson := Draw.new()
var hud := Hud.new()
var camera := Camera3D.new()
var arrows: Array[Arrow] = []
var thunk_player := AudioStreamPlayer.new()
var shots := 0
var stuck_order: Array[Arrow] = []
var peek_in := -1.0
var aim := Vector3.RIGHT
var shot_log: Array = []
var ticks := 0
var cam_position := Vector3.ZERO
var cam_look := Vector3.ZERO


func _ready() -> void:
	# After the lesson and the plushes' own steps in a frame, so it reads the draw they just made.
	process_priority = 10
	add_child(scenery)
	scenery.build()
	archer = ARCHER_SCENE.instantiate()
	add_child(archer)
	archer.position = Vector3(ARCHER_X, 0.0, 0.0)
	peeker = PEEKER_SCENE.instantiate()
	add_child(peeker)
	for i in POOL:
		var arrow := Arrow.new()
		add_child(arrow)
		arrow.stuck.connect(_on_stuck)
		arrows.append(arrow)
	add_child(camera)
	camera.current = true
	var attributes := CameraAttributesPractical.new()
	attributes.dof_blur_far_enabled = true
	attributes.dof_blur_far_distance = 11.0
	attributes.dof_blur_far_transition = 14.0
	attributes.dof_blur_amount = 0.06
	camera.attributes = attributes
	lesson.camera = camera
	lesson.step = stage
	add_child(lesson)
	lesson.loosed.connect(_on_loosed)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.lesson = lesson
	layer.add_child(hud)
	thunk_player.stream = THUNK
	thunk_player.volume_db = THUNK_DB
	thunk_player.max_polyphony = 3
	add_child(thunk_player)
	var rig: Dictionary = RIGS["wide"] if get_viewport().get_visible_rect().size.x >= get_viewport().get_visible_rect().size.y else RIGS["tall"]
	rig_camera(rig["position"], rig["look"], rig["fov"], rig["keep_width"])
	hud.meter_at = rig["meter"]
	_aim()
	reset()


## Put the camera where it looks at the archer and the target. The lesson keeps this transform and field of view as its own "before".
func rig_camera(at: Vector3, look: Vector3, fov: float, keep_width: bool) -> void:
	cam_position = at
	cam_look = look
	camera.keep_aspect = Camera3D.KEEP_WIDTH if keep_width else Camera3D.KEEP_HEIGHT
	camera.fov = fov
	camera.global_position = at
	camera.look_at(look, Vector3.UP)
	lesson.camera_rest = camera.global_transform
	lesson.fov_rest = fov
	_face_camera()


## The aim from `from`: the elevation that sends a full-speed arrow to the middle of the target. A slower arrow is aimed the same
## way and drops further on the way, so it lands lower.
func _aim() -> void:
	aim = _aim_from(archer.to_global(archer.local_of(Archer.GRIP + Vector3(0.1, 0.0, 0.0))))


func _aim_from(from: Vector3) -> Vector3:
	var to := Vector3(Scenery.TARGET_X, Scenery.TARGET_Y, 0.0) + AIM_TRIM
	var gravity := 9.8 * Arrow.GRAVITY_SCALE
	var run := Vector2(to.x - from.x, to.z - from.z).length()
	var rise := to.y - from.y
	var v := Draw.ARROW_SPEED_FULL
	var root := sqrt(maxf(v * v * v * v - gravity * (gravity * run * run + 2.0 * rise * v * v), 0.0))
	var angle := atan((v * v - root) / (gravity * run))
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z).normalized()
	return (flat * cos(angle) + Vector3.UP * sin(angle)).normalized()


## The plushes' faces turn toward the camera, the archer's head over a body that is turned a little toward it already.
func _face_camera() -> void:
	# The archer's head turns toward the audience's side of the range, the same for a tall and a wide window, so a shot leaves from
	# the same place whatever the window's shape.
	var to_camera := AUDIENCE - archer.global_position
	var angle := archer.global_transform.basis.z.signed_angle_to(Vector3(to_camera.x, 0.0, to_camera.z).normalized(), Vector3.UP)
	archer.look_toward = -rad_to_deg(angle) * 0.7
	var to_peeker := cam_position - peeker.global_position
	peeker.rotation.y = atan2(to_peeker.x, to_peeker.z) - deg_to_rad(18.0)
	peeker.look_toward = 0.0


## Start again at this stage: the arrows back on the quiver, both plushes at rest, no draw, no hold, normal time.
func reset() -> void:
	ticks = 0
	shots = 0
	peek_in = -1.0
	stuck_order.clear()
	shot_log.clear()
	lesson.step = stage
	lesson.reset()
	for arrow in arrows:
		arrow.reset_to(Transform3D(Basis.IDENTITY, Vector3(0.0, -10.0, 0.0)))
	archer.reset_pose()
	peeker.reset_pose()
	hud.shown = stage >= Draw.Step.DRAW
	hud.guide.text = "Hold the left mouse button or Space to draw, release to shoot    0 to 4: add a step    R: reset    H: hide this\nstage %d  ·  %s" % [stage, STAGE_NAMES[stage]]
	_face_camera()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		if KEY_STAGES.has(key.keycode):
			stage = KEY_STAGES[key.keycode]
			reset()
			return
		if key.keycode == KEY_R:
			reset()
			return
		if key.keycode == KEY_H:
			hud.guide.visible = not hud.guide.visible
			return
	if event.is_action_pressed(&"draw"):
		_press()
	elif event.is_action_released(&"draw"):
		lesson.release()


## The button went down: with an arrow on the string the archer starts to draw. The plain version fires at once.
func _press() -> void:
	if not archer.is_ready() or lesson.loose_pending:
		return
	lesson.press()
	archer.begin_draw()
	if stage == Draw.Step.PLAIN:
		lesson.release()


func _physics_process(_delta: float) -> void:
	ticks += 1


func _process(delta: float) -> void:
	archer.draw = lesson.draw
	archer.step(delta)
	peeker.step(delta)
	# The peeker ducks once the draw tightens, and creeps out again a moment after an arrow lands.
	if lesson.holding and lesson.step >= Draw.Step.DRAW and lesson.draw > DUCK_AT:
		peeker.duck()
	if peek_in >= 0.0:
		peek_in -= delta
		if peek_in <= 0.0:
			if lesson.holding and lesson.draw > DUCK_AT:
				peek_in = 0.3
			else:
				peek_in = -1.0
				peeker.emerge()


## The string was let go and the hit-stop (if any) is over: the arrow leaves the string along the aim, at the lesson's speed.
func _on_loosed(draw_at_release: float, speed: float) -> void:
	var tip := archer.nocked.global_position
	aim = _aim_from(tip)
	archer.loose()
	var arrow := arrows[shots % POOL]
	arrow.launch(tip, aim, speed, shots)
	shot_log.append({"shot": shots, "draw": snappedf(draw_at_release, 0.0001), "speed": snappedf(speed, 0.0001),
			"tick": ticks, "launched_at": tip})
	shots += 1


## An arrow stopped in something. The target's middle is the origin of the offset the log keeps.
func _on_stuck(arrow: Arrow) -> void:
	thunk_player.play()
	peeker.shiver()
	var offset := arrow.landed_at - Vector3(Scenery.TARGET_X, Scenery.TARGET_Y, 0.0)
	for row: Dictionary in shot_log:
		if row["shot"] == arrow.shot:
			row["landed"] = arrow.landed_at
			row["offset"] = offset
			row["hit"] = arrow.hit_name
			row["land_tick"] = ticks
	stuck_order.append(arrow)
	if stuck_order.size() > MAX_STUCK:
		var oldest: Arrow = stuck_order.pop_front()
		oldest.retire(RETIRE_SECONDS)
	peek_in = PEEK_AGAIN_SECONDS
