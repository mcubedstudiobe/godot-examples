class_name Launcher
extends Node3D
## The row of bottles with a rocket standing in each, and the order of a launch: the celebrant shuffles to the bottle, touches its sparkler to the
## fuse, the fuse fizzes, and the rocket goes up. What happens to the rocket after that is rocket.gd, the lesson.

## Where each bottle stands (x), and where the celebrant stands to light it. The row runs away from the celebrant, to its right.
const BOTTLE_X := [-0.2, -0.58, -0.96]
const BOTTLE_Z := -0.4
const STATIONS := [0.4, 0.02, -0.36]
## The height of a standing rocket's tail, and where its fuse sticks out from the tail.
const TAIL_HEIGHT := 0.5
const FUSE_OFFSET := Vector3(0.0, -0.02, 0.0)
## Where each rocket explodes, and which palette its burst uses.
const BURSTS := [Vector3(-2.19, 6.01, -9.68), Vector3(-0.58, 5.92, -9.69), Vector3(-1.65, 6.06, -9.67)]
## The same three for a wide window, where the sky is shorter: lower, so a burst stays out of the top of the frame.
const BURSTS_WIDE := [Vector3(-7.96, 4.91, -13.10), Vector3(-4.16, 4.98, -13.09), Vector3(7.12, 5.89, -14.87)]
const PALETTES := [0, 1, 2]
## Seconds from a press to the plush touching the fuse, how long the sparkler stays on it, and the whoosh's loudness.
const SHUFFLE_WAIT := 0.45
const LIGHT_SECONDS := 0.55
const HOLD_SECONDS := 0.4
const WHOOSH_DB := -9.0

signal fuse_lit
signal rocket_exploded(at: Vector3)

var lighter: Lighter
var level: Node
var stage := 0
var wide := false
var next_index := 0
var rockets: Array[Rocket] = []
var sequence: Tween
var whoosh := AudioStreamPlayer3D.new()


func build() -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("#0d3b24")
	glass.roughness = 0.1
	glass.metallic = 0.2
	glass.clearcoat_enabled = true
	glass.clearcoat = 1.0
	glass.clearcoat_roughness = 0.04
	glass.emission_enabled = true
	glass.emission = Color("#0b4a2d")
	glass.emission_energy_multiplier = 0.45
	var label := StandardMaterial3D.new()
	label.albedo_color = Color("#efe3c2")
	label.roughness = 0.7
	var profile := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.078, 0.02), Vector2(0.082, 0.1), Vector2(0.08, 0.2), Vector2(0.07, 0.27),
		Vector2(0.045, 0.32), Vector2(0.03, 0.36), Vector2(0.028, 0.41), Vector2(0.036, 0.425), Vector2(0.036, 0.44), Vector2(0.0, 0.44),
	])
	for x: float in BOTTLE_X:
		var bottle := MeshInstance3D.new()
		bottle.mesh = Lathe.mesh(profile, 28, true)
		bottle.material_override = glass
		bottle.position = Vector3(x, 0.0, BOTTLE_Z)
		add_child(bottle)
		var band := CylinderMesh.new()
		band.top_radius = 0.083
		band.bottom_radius = 0.083
		band.height = 0.1
		band.radial_segments = 28
		band.rings = 1
		var band_node := MeshInstance3D.new()
		band_node.mesh = band
		band_node.material_override = label
		band_node.position = Vector3(x, 0.14, BOTTLE_Z)
		band_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(band_node)
	whoosh.stream = load("res://sounds/launch.wav")
	whoosh.volume_db = WHOOSH_DB
	whoosh.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	add_child(whoosh)
	reset()


## Stand a fresh rocket in every bottle and put the row back as it was.
func reset() -> void:
	if sequence != null:
		sequence.kill()
	for r in rockets:
		if is_instance_valid(r):
			r.queue_free()
	rockets.clear()
	next_index = 0
	for i in BOTTLE_X.size():
		var rocket := Rocket.new()
		rocket.name = "Rocket%d" % (i + 1)
		rocket.level = level
		rocket.target = bursts()[i]
		rocket.palette = PALETTES[i]
		rocket.seed_base = 100 * (i + 1)
		rocket.exploded.connect(func(at: Vector3) -> void: rocket_exploded.emit(at))
		add_child(rocket)
		rocket.global_position = Vector3(BOTTLE_X[i], TAIL_HEIGHT, BOTTLE_Z)
		rockets.append(rocket)


func bursts() -> Array:
	return BURSTS_WIDE if wide else BURSTS


func fuse_world(i: int) -> Vector3:
	return Vector3(BOTTLE_X[i], TAIL_HEIGHT, BOTTLE_Z) + FUSE_OFFSET


func can_launch() -> bool:
	return next_index < BOTTLE_X.size() and (sequence == null or not sequence.is_running())


## Launch the next rocket in the row.
func launch() -> void:
	if not can_launch():
		return
	var i := next_index
	next_index += 1
	lighter.shuffle_to(STATIONS[i])
	sequence = create_tween()
	sequence.tween_interval(SHUFFLE_WAIT)
	sequence.tween_callback(lighter.touch.bind(fuse_world(i)))
	sequence.tween_interval(LIGHT_SECONDS)
	sequence.tween_callback(_fizz.bind(i))
	sequence.tween_interval(HOLD_SECONDS)
	sequence.tween_callback(_lift_off.bind(i))


## The fuse catches: a hiss of fine sparks at the tail.
func _fizz(i: int) -> void:
	fuse_lit.emit()
	var spark := Effects.make_fuse_fizz(i)
	level.add_child(spark)
	spark.global_position = fuse_world(i)
	spark.restart()
	spark.finished.connect(spark.queue_free)


func _lift_off(i: int) -> void:
	var rocket := rockets[i]
	rocket.step_reparent = stage >= 1
	rocket.step_stop_trail = stage >= 2
	rocket.step_clean_up = stage >= 3
	lighter.release()
	whoosh.global_position = rocket.global_position
	whoosh.play()
	rocket.ignite()
