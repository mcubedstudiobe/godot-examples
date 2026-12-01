class_name Garden
extends Node3D
## A sunny vegetable garden. A plush gardener pulls turnips out of a raised bed, and every pull adds XP to a bar with a
## level number. Press 0 for the plain level-up, then 1 to 5 to add each step of level_up.gd on top of the one before.
## Space pulls the next turnip: the third one is the giant, and it takes the level from four to five.
##
## This file is the garden: the turnips, the camera and the hand-off from a pull to the XP bar. The lesson is in
## level_up.gd.

const GARDENER_SCENE := preload("res://gardener.tscn")
const POP := preload("res://sounds/soil_pop.wav")
const KEY_STAGES := {KEY_0: 0, KEY_1: 1, KEY_2: 2, KEY_3: 3, KEY_4: 4, KEY_5: 5}
const STAGE_NAMES := [
	"the plain level-up: the bar fills at a steady pace and the number changes from 4 to 5",
	"step 1: the fill is eased in, so it picks up speed as it nears the end",
	"step 2: a hold of a quarter of a second with nothing happening, then the gardener hoists the giant turnip",
	"step 3: a ring of light expands from the bar",
	"step 4: the banner arrives oversized and bounces down to its size",
	"step 5: each stat counts up with a soft tick",
]
## The turnips in the order they are pulled: where each one stands on the bed (x and z), its bulb radius in metres, how many
## leaves it has and how much XP it is worth. The fourth is the giant, and it is worth more than the bar needs.
const PLAN := [
	{"at": Vector2(0.3, 0.6), "radius": 0.15, "leaves": 6, "xp": 90},
	{"at": Vector2(-0.32, 0.6), "radius": 0.16, "leaves": 6, "xp": 110},
	{"at": Vector2(0.04, 0.58), "radius": 0.15, "leaves": 5, "xp": 120},
	{"at": Vector2(-0.02, 0.46), "radius": 0.4, "leaves": 8, "xp": 380, "giant": true, "leaf_scale": 0.32},
	{"at": Vector2(0.5, 0.62), "radius": 0.15, "leaves": 6, "xp": 100},
	{"at": Vector2(-0.5, 0.62), "radius": 0.16, "leaves": 6, "xp": 100},
	{"at": Vector2(0.8, 0.5), "radius": 0.14, "leaves": 5, "xp": 100},
]
## Turnips that only stand in the bed, to fill it: x, z and radius.
const BACKDROP := [
	Vector3(-1.9, -0.7, 0.17), Vector3(-1.45, -0.95, 0.15), Vector3(-0.5, -0.95, 0.16), Vector3(0.4, -1.0, 0.15),
	Vector3(1.0, -0.75, 0.16), Vector3(1.85, -0.5, 0.15), Vector3(2.05, 0.35, 0.14), Vector3(-2.0, 0.3, 0.15),
	Vector3(-1.25, 0.55, 0.14),
]
const SEED := 20261201
const ORB_START_LIFT := 0.1
## How long the gardener keeps the turnip overhead after the last tick before it lowers it.
const HOIST_AFTER_SECONDS := 0.4

@export var stage: LevelUp.Stage = LevelUp.Stage.STATS

var scenery := Scenery.new()
var gardener: Gardener
var puffs := Puffs.new()
var camera := Camera3D.new()
var level_up := LevelUp.new()
var guide := Label.new()
var turnips: Array[Turnip] = []
var backdrop: Array[Turnip] = []
var holes: Array[MeshInstance3D] = []
var pile: Array[Turnip] = []
## Crate slots handed out so far. A slot is reserved when a pull is accepted, not when the turnip lands, so a press during the
## wipe (while the last turnip is still flying) never gets the same slot.
var crate_slots_taken := 0
var pop_player := AudioStreamPlayer.new()
var next_pull := 0
var ticks := 0
var rng := RandomNumberGenerator.new()
var cam_position := Vector3(-1.05, 1.45, 6.3)
var cam_look := Vector3(-1.1, 1.62, 0.0)
var plush_yaw := 0.0
var hole_material := StandardMaterial3D.new()


func _ready() -> void:
	add_child(scenery)
	scenery.build()
	add_child(puffs)
	gardener = GARDENER_SCENE.instantiate()
	add_child(gardener)
	gardener.position = Vector3(0.0, Scenery.SOIL_Y, 0.0)
	hole_material.albedo_color = Color("#2b170c")
	hole_material.roughness = 1.0
	_plant()
	add_child(camera)
	camera.current = true
	camera.fov = 31.0
	var attributes := CameraAttributesPractical.new()
	attributes.dof_blur_far_enabled = true
	attributes.dof_blur_far_distance = 5.2
	attributes.dof_blur_far_transition = 3.0
	attributes.dof_blur_amount = 0.07
	camera.attributes = attributes
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(level_up)
	pop_player.stream = POP
	pop_player.volume_db = -2.0
	add_child(pop_player)
	level_up.released.connect(_on_released)
	level_up.finished.connect(_on_finished)
	gardener.gripped.connect(_on_gripped)
	gardener.popped.connect(_on_popped)
	gardener.landed.connect(_on_landed)
	_add_guide(layer)
	reset()


## Plant every turnip: the ones that get pulled, and the backdrop.
func _plant() -> void:
	for i in PLAN.size():
		var plan: Dictionary = PLAN[i]
		var turnip := Turnip.new().setup(float(plan["radius"]), int(plan["leaves"]), 100 + i, float(plan.get("leaf_scale", 1.0)))
		add_child(turnip)
		turnips.append(turnip)
	for i in BACKDROP.size():
		var spot: Vector3 = BACKDROP[i]
		var turnip := Turnip.new().setup(spot.z, 6, 300 + i)
		add_child(turnip)
		backdrop.append(turnip)
		turnip.home = Vector3(spot.x, Scenery.SOIL_Y - turnip.buried_depth(), spot.y)
		turnip.position = turnip.home
		turnip.rotation.y = float(i) * 1.7
	for i in PLAN.size():
		var hole := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 1.0
		disc.bottom_radius = 1.0
		disc.height = 0.01
		disc.radial_segments = 28
		hole.mesh = disc
		hole.material_override = hole_material
		hole.visible = false
		hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(hole)
		holes.append(hole)


## Start the garden again at this stage: every turnip back in the soil, the pile empty, the bar at level four.
func reset() -> void:
	ticks = 0
	next_pull = 0
	rng.seed = SEED
	level_up.stage = stage
	gardener.reset_pose()
	puffs.reset()
	for p in pile:
		p.visible = true
	pile.clear()
	crate_slots_taken = 0
	for i in PLAN.size():
		var plan: Dictionary = PLAN[i]
		var turnip := turnips[i]
		if turnip.get_parent() != self:
			turnip.reparent(self, false)
		turnip.home = Vector3(float((plan["at"] as Vector2).x), Scenery.SOIL_Y - turnip.buried_depth(), float((plan["at"] as Vector2).y))
		turnip.position = turnip.home
		turnip.rotation = Vector3(0.0, float(i) * 2.3, 0.0)
		turnip.set_shake(0.0)
		holes[i].visible = false
	level_up.reset()
	_place_camera()
	_place_hud()
	_face_camera()
	guide.text = "Space: pull a turnip    0 to 5: add a step    R: reset    H: hide this\nstage %d  ·  %s" % [stage, STAGE_NAMES[stage]]


func _place_camera() -> void:
	camera.global_position = cam_position
	camera.look_at(cam_look, Vector3.UP)


func _place_hud() -> void:
	level_up.place(get_viewport().get_visible_rect().size)


## The gardener faces the camera, with the head a little further round, so its face is never turned away.
func _face_camera() -> void:
	var to_camera := cam_position - gardener.global_position
	gardener.rotation.y = atan2(to_camera.x, to_camera.z) + deg_to_rad(plush_yaw)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if KEY_STAGES.has(key.keycode):
		stage = KEY_STAGES[key.keycode]
		reset()
	elif key.keycode == KEY_R:
		reset()
	elif key.keycode == KEY_H:
		guide.visible = not guide.visible
	elif key.keycode == KEY_SPACE:
		_pull()


func _physics_process(delta: float) -> void:
	ticks += 1
	gardener.step(delta)
	puffs.step(delta)


## Space: start the next pull. A press while the gardener is still working is ignored.
func _pull() -> void:
	if gardener.is_busy() or next_pull >= PLAN.size():
		return
	var plan: Dictionary = PLAN[next_pull]
	gardener.pull(turnips[next_pull], scenery.crate_slot(crate_slots_taken), plan.get("giant", false))
	crate_slots_taken += 1


func _current_plan() -> Dictionary:
	return PLAN[clampi(next_pull, 0, PLAN.size() - 1)]


## The gardener has hold of the leaves. The giant turnip is stubborn: the bar starts to fill while the gardener strains.
func _on_gripped(turnip: Turnip) -> void:
	if _current_plan().get("giant", false):
		level_up.start_fill()


## The turnip has left the soil: soil flies and the pull pays out. A giant one pays out through the bar's fill instead.
func _on_popped(turnip: Turnip) -> void:
	var plan := _current_plan()
	var at := Vector3(turnip.home.x, Scenery.SOIL_Y + 0.02, turnip.home.z)
	var giant: bool = plan.get("giant", false)
	puffs.burst(at, 1.8 if giant else 1.0)
	pop_player.pitch_scale = 0.8 if giant else 1.0 + rng.randf_range(-0.05, 0.05)
	pop_player.play()
	var hole := holes[next_pull]
	hole.visible = true
	hole.global_position = Vector3(turnip.home.x, Scenery.SOIL_Y + 0.004, turnip.home.z)
	hole.scale = Vector3(turnip.radius * 0.8, 1.0, turnip.radius * 0.8)
	if not giant:
		level_up.add_xp(int(plan["xp"]), camera.unproject_position(turnip.crown() + Vector3(0.0, ORB_START_LIFT, 0.0)))
	next_pull += 1


func _on_landed(turnip: Turnip) -> void:
	pile.append(turnip)


## The hold is over: let the stubborn turnip go. With the hold on, the gardener hoists it; without, it is an ordinary pull.
func _on_released() -> void:
	gardener.release(stage >= LevelUp.Stage.HOLD)


func _on_finished() -> void:
	await get_tree().create_timer(HOIST_AFTER_SECONDS, false, true).timeout
	gardener.lower()


func _add_guide(layer: CanvasLayer) -> void:
	guide.position = Vector2(8.0, 5.0)
	guide.add_theme_font_size_override(&"font_size", 8)
	guide.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	guide.add_theme_constant_override(&"outline_size", 3)
	layer.add_child(guide)
