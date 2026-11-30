class_name Forest
extends Node3D
## The glowing mushroom forest at dusk: a plush runs a winding path through coins and gems.
## Press 0 for the plain version, then 1 to 4 to add each step on top of the one before. R runs again.

const KEY_STAGES := {KEY_0: 0, KEY_1: 1, KEY_2: 2, KEY_3: 3, KEY_4: 4}
const CAMERA_FOLLOW := 7.0
## How far the camera leans toward the last coin during the detour (0 = never, 1 = fully).
const DETOUR_FRAMING := 0.35
const CAMERA_TURN := 2.6

var stage := 0
var camera := Camera3D.new()
var scenery := Scenery.new()
var runner := Runner.new()
var loot := Loot.new()
var hud := Hud.new()
## Where the camera sits and what it looks at, in the runner's frame: (right, up, ahead) of the plush.
var cam_offset := Vector3(4.2, 2.2, 4.0)
var look_offset := Vector3(0.0, 1.1, 1.7)
var cam_position := Vector3.ZERO
var cam_look := Vector3.ZERO
var cam_yaw := 0.0
var counter_at := Vector2(0.87, 0.14)
var counter_scale := 1.0


func _ready() -> void:
	seed(20261130)
	add_child(scenery)
	scenery.build()
	add_child(runner)
	add_child(loot)
	add_child(hud)
	add_child(camera)
	camera.fov = 28.0
	camera.current = true
	loot.setup(runner, camera, hud)
	loot.collected.connect(runner.on_collected)
	if get_viewport().get_visible_rect().size.aspect() < 1.0:
		counter_at = Vector2(0.28, 0.17)
		counter_scale = 1.45
		cam_offset = Vector3(1.0, 2.2, 5.0)
		look_offset = Vector3(0.0, 0.5, 1.0)
		camera.keep_aspect = Camera3D.KEEP_WIDTH
		camera.fov = 32.0
	set_stage(0)


## Start a run at a stage (0 plain, 1 to 4 the steps) from `along` metres down the path.
func set_stage(new_stage: int, along: float = Trail.START) -> void:
	stage = new_stage
	runner.start(stage, along)
	loot.reset(stage)
	hud.place(counter_at, counter_scale)
	_snap_camera()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if KEY_STAGES.has(key.keycode):
		set_stage(KEY_STAGES[key.keycode])
	elif key.keycode == KEY_R:
		set_stage(stage)


func _physics_process(delta: float) -> void:
	runner.step(delta)
	_follow_camera(delta, false)
	loot.step(delta)


func _snap_camera() -> void:
	cam_yaw = runner.yaw
	_follow_camera(1.0 / 60.0, true)


## The camera rides ahead of the plush, to one side, and turns with the path.
func _follow_camera(delta: float, snap: bool) -> void:
	cam_yaw = lerp_angle(cam_yaw, runner.yaw, 1.0 - exp(-CAMERA_TURN * delta))
	var frame := Basis(Vector3.UP, cam_yaw)
	var focus := runner.global_position
	var forward := frame * Vector3.BACK
	var right := forward.cross(Vector3.UP)
	var want := focus + right * cam_offset.x + Vector3.UP * cam_offset.y + forward * cam_offset.z
	var look := focus + right * look_offset.x + Vector3.UP * look_offset.y + forward * look_offset.z
	# On the detour the frame leans toward the last coin, so both the plush and its prize stay on screen.
	var prize := Trail.place(Trail.LAST_ALONG, Trail.LAST_ACROSS) + Vector3.UP * Trail.HOVER
	var lean := DETOUR_FRAMING * runner.detour
	want = want.lerp(want + (prize - focus) * 0.7, lean)
	look = look.lerp(prize.lerp(focus, 0.25), lean)
	var k := 1.0 if snap else 1.0 - exp(-CAMERA_FOLLOW * delta)
	cam_position = cam_position.lerp(want, k)
	cam_look = cam_look.lerp(look, k)
	camera.global_position = cam_position
	camera.look_at(cam_look, Vector3.UP)
