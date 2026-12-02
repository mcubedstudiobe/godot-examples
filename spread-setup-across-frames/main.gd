class_name Main
extends Node3D
## A small stadium at dusk. Press G and the crowd of spectators is seated. A mascot keeps three balls in the air on the pitch; the graph across the top is the
## set-up time each frame really took, and the line on it is the budget.
##
## Press 0 to 4 to pick how the crowd is seated: all in one frame (the wrong way), or cut into jobs, run under a budget, handed back as rows, and cancelled when the
## match changes (the steps are listed in setup_queue.gd and stand.gd). N changes the match, R starts again.
##
## This file is the place: the camera, the input, and wiring the stand, the queue and the graph together. The lesson is in setup_queue.gd.

const KEY_STEPS := {KEY_0: 0, KEY_1: 1, KEY_2: 2, KEY_3: 3, KEY_4: 4}
const STEP_NAMES := [
	"step 0: every spectator in one frame",
	"step 1: one job per spectator, held in a list",
	"step 2: the list runs from the front until the budget is spent, each frame",
	"step 3: one job per row, which hands its seats back to the front of the list",
	"step 4: a change of match cancels the list",
]
## The camera, with a set-up for a tall window (a phone) and for a wide one: where it stands, what it looks at, its field of view (horizontal when the window is tall, vertical when it is wide) and where the mascot juggles.
const RIGS := {
	"tall": {"position": Vector3(0.0, 1.75, 2.0), "look": Vector3(0.0, 3.5, -9.0), "fov": 70.0, "keep_width": true, "mascot": Vector3(-1.7, 0.0, -4.6), "mascot_scale": 2.0},
	"wide": {"position": Vector3(0.0, 0.5, 3.5), "look": Vector3(0.0, 5.0, -9.0), "fov": 68.0, "keep_width": false, "mascot": Vector3(-3.4, 0.0, -4.4), "mascot_scale": 2.0},
}
## How long to wait, in real time, between silencing the sounds and quitting.
const CLOSE_WAIT_MSEC := 300

@export var step := 0

var stand := Stand.new()
var queue := SetupQueue.new()
var hud := Hud.new()
var mascot: Mascot
var camera := Camera3D.new()
var environment := Environment.new()
var key := DirectionalLight3D.new()
var fill := DirectionalLight3D.new()
var rim := DirectionalLight3D.new()
var guide := Label.new()
var murmur := AudioStreamPlayer.new()
var pop := AudioStreamPlayer.new()
var tap := AudioStreamPlayer.new()
var swoosh := AudioStreamPlayer.new()
var scene_id := 0
var rig := "tall"
var frame := 0
var taps := 0
var rows_seated := 0
## Off while you play. A recorder sets it to keep one row per frame in `frame_rows`: frame, step, match, set-up microseconds, jobs run, jobs waiting, spectators seated.
var log_frames := false
var frame_rows: Array = []
var ran_now := 0


func _ready() -> void:
	get_tree().auto_accept_quit = false
	# After the queue has worked and the graph has been fed, so the log reads this frame's numbers.
	process_priority = 200
	add_child(stand)
	_world()
	_environment()
	_lights()
	mascot = preload("res://mascot.tscn").instantiate()
	mascot.rotation.y = deg_to_rad(14.0)
	add_child(mascot)
	add_child(queue)
	queue.frame_done.connect(_on_work)
	stand.work_done.connect(_on_work)
	hud.queue = queue
	add_child(hud)
	queue.frame_done.connect(hud.work)
	stand.work_done.connect(hud.work)
	add_child(camera)
	camera.current = true
	_sounds()
	mascot.caught.connect(_on_caught)
	var size := get_viewport().get_visible_rect().size
	rig = "wide" if size.x >= size.y else "tall"
	camera.keep_aspect = Camera3D.KEEP_WIDTH if RIGS[rig]["keep_width"] else Camera3D.KEEP_HEIGHT
	_guide()
	set_step(step)
	apply_camera()
	stand.warm_up()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		silence()
		OS.delay_msec(CLOSE_WAIT_MSEC)
		get_tree().quit()


func silence() -> void:
	for player: AudioStreamPlayer in [murmur, pop, tap, swoosh]:
		player.stop()


func _on_work(_usec: int, ran: int, _left: int) -> void:
	ran_now += ran


func _sounds() -> void:
	var files := {"murmur": murmur, "pop": pop, "tap": tap, "swoosh": swoosh}
	for name: String in files:
		var path := "res://sounds/%s.wav" % name
		var player: AudioStreamPlayer = files[name]
		if ResourceLoader.exists(path):
			player.stream = load(path)
		add_child(player)
	murmur.volume_db = -80.0
	if murmur.stream is AudioStreamWAV:
		# The crowd noise is cut so its end runs into its start: loop the whole recording.
		var crowd_noise := murmur.stream as AudioStreamWAV
		crowd_noise.loop_mode = AudioStreamWAV.LOOP_FORWARD
		crowd_noise.loop_end = int(crowd_noise.get_length() * crowd_noise.mix_rate)
		murmur.play()


func _on_caught() -> void:
	if tap.stream == null:
		return
	taps += 1
	tap.pitch_scale = 0.94 + 0.06 * float(taps % 3)
	tap.volume_db = -26.0
	tap.play()


func _environment() -> void:
	var sky_material := ShaderMaterial.new()
	sky_material.shader = load("res://dusk.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_material
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#5a64a0")
	environment.ambient_light_energy = 0.9
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.0
	environment.glow_enabled = true
	environment.glow_intensity = 0.7
	environment.glow_bloom = 0.05
	environment.glow_hdr_threshold = 1.0
	environment.fog_enabled = true
	environment.fog_light_color = Color("#6a5a9a")
	environment.fog_density = 0.006
	environment.fog_sky_affect = 0.0
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.06
	environment.adjustment_saturation = 1.12
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _lights() -> void:
	# The floodlights: one strong warm-white light from above and in front, with shadows, so the mascot and the pitch are lit as under lamps.
	key.basis = Basis.looking_at(-Vector3(0.35, 0.8, 0.55).normalized())
	key.light_color = Color("#fff0d6")
	key.light_energy = 1.7
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 24.0
	add_child(key)
	# A cool fill from the camera's side with no shadows, so nobody's face is left in the dark.
	fill.basis = Basis.looking_at(-Vector3(-0.3, 0.3, 1.0).normalized())
	fill.light_color = Color("#c9d6ff")
	fill.light_energy = 0.6
	add_child(fill)
	# A rim from behind the stand's top, so the mascot's outline stands off the crowd.
	rim.basis = Basis.looking_at(-Vector3(0.4, 0.6, -0.8).normalized())
	rim.light_color = Color("#ffb88a")
	rim.light_energy = 0.4
	add_child(rim)


## The pitch and what is round it: grass, a dark apron, a far skyline.
func _world() -> void:
	var pitch := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(70.0, 40.0)
	pitch.mesh = plane
	var grass := ShaderMaterial.new()
	grass.shader = load("res://pitch.gdshader")
	pitch.material_override = grass
	pitch.position = Vector3(0.0, 0.0, 4.0)
	add_child(pitch)
	var apron := MeshInstance3D.new()
	var apron_mesh := PlaneMesh.new()
	apron_mesh.size = Vector2(120.0, 80.0)
	apron.mesh = apron_mesh
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("#1a2030")
	dark.roughness = 1.0
	apron.material_override = dark
	apron.position = Vector3(0.0, -0.02, -20.0)
	add_child(apron)
	var skyline := Node3D.new()
	add_child(skyline)
	var building := StandardMaterial3D.new()
	building.albedo_color = Color("#1b2038")
	building.roughness = 1.0
	var window := StandardMaterial3D.new()
	window.albedo_color = Color("#ffd98a")
	window.emission_enabled = true
	window.emission = Color("#ffcf6a")
	window.emission_energy_multiplier = 2.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 26:
		var w := rng.randf_range(3.0, 7.0)
		var h := rng.randf_range(6.0, 20.0)
		var x := -60.0 + i * 4.6
		var b := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(w, h, 4.0)
		b.mesh = mesh
		b.position = Vector3(x, h / 2.0, -60.0 + rng.randf_range(-3.0, 3.0))
		b.material_override = building
		skyline.add_child(b)
		for k in rng.randi_range(3, 9):
			var lit := MeshInstance3D.new()
			var quad := BoxMesh.new()
			quad.size = Vector3(0.5, 0.7, 0.1)
			lit.mesh = quad
			lit.position = Vector3(rng.randf_range(-w / 2.0 + 0.6, w / 2.0 - 0.6), rng.randf_range(-h / 2.0 + 1.0, h / 2.0 - 1.0), 2.05)
			lit.material_override = window
			b.add_child(lit)


func _guide() -> void:
	guide.text = "0-4: how the crowd is seated   G: seat the crowd   S: seat one   N: change the match   R: start again\n" + STEP_NAMES[step]
	guide.position = Vector2(8.0, 6.0)
	guide.add_theme_font_size_override(&"font_size", 9)
	guide.add_theme_color_override(&"font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
	guide.add_theme_constant_override(&"shadow_offset_x", 1)
	guide.add_theme_constant_override(&"shadow_offset_y", 1)
	var layer := CanvasLayer.new()
	layer.layer = 8
	layer.add_child(guide)
	add_child(layer)


func set_step(n: int) -> void:
	step = n
	# From step 2 the list runs a frame at a time; at step 1 it only holds the jobs.
	queue.running = n >= 2
	guide.text = "0-4: how the crowd is seated   G: seat the crowd   S: seat one   N: change the match   R: start again\n" + STEP_NAMES[n]


## Seat the crowd the way the step says.
func go() -> void:
	match step:
		0:
			stand.spawn_all(scene_id)
		1, 2:
			for index in Stand.SPECTATOR_COUNT:
				queue.add(stand.seat.bind(index, scene_id))
		_:
			for row_index in Stand.ROWS:
				queue.add(stand.row.bind(row_index, scene_id))


## The match changes: the stand empties and the colours change. From step 4 the list is cancelled with it; before that, whatever was waiting in it carries on and
## seats the old match's spectators in the new one.
func change_scene() -> void:
	if step >= 4:
		queue.cancel()
	stand.clear()
	scene_id += 1
	stand.apply_scene(scene_id)
	if swoosh.stream != null:
		swoosh.volume_db = -22.0
		swoosh.play()


func reset() -> void:
	queue.cancel()
	stand.clear()
	scene_id = 0
	stand.apply_scene(0)
	stand.seated = 0
	rows_seated = 0
	hud.clear()
	mascot.reset_pose()
	apply_camera()


func _unhandled_key_input(event: InputEvent) -> void:
	var e := event as InputEventKey
	if e == null or not e.pressed or e.echo:
		return
	if KEY_STEPS.has(e.physical_keycode):
		set_step(KEY_STEPS[e.physical_keycode])
	elif e.physical_keycode == KEY_G:
		go()
	elif e.physical_keycode == KEY_S:
		stand.spawn_one(scene_id)
		hud.tag("1 spectator: %.1f ms" % (hud.pending_usec / 1000.0))
	elif e.physical_keycode == KEY_N:
		change_scene()
	elif e.physical_keycode == KEY_R:
		reset()


func apply_camera() -> void:
	var r: Dictionary = RIGS[rig]
	camera.fov = r["fov"]
	mascot.position = r["mascot"]
	mascot.scale = Vector3.ONE * float(r["mascot_scale"])
	camera.global_position = r["position"]
	camera.look_at(r["look"], Vector3.UP)


@warning_ignore("integer_division")
func _process(delta: float) -> void:
	mascot.juggle(delta)
	# One soft pop each frame that a new row has been seated, however many rows that was; the crowd's murmur swells with the stand.
	var rows := stand.seated / Stand.SEATS_PER_ROW
	if rows > rows_seated and pop.stream != null:
		pop.pitch_scale = 0.9 + 0.2 * float(rows) / Stand.ROWS
		pop.volume_db = -24.0
		pop.play()
	rows_seated = rows
	if murmur.stream != null:
		murmur.volume_db = lerpf(-60.0, -30.0, float(stand.seated) / Stand.SPECTATOR_COUNT) if stand.seated > 0 else -80.0
	if log_frames:
		frame_rows.append([frame, step, scene_id, hud.last_usec, ran_now, queue.jobs.size(), stand.seated, mascot.beat_index])
	ran_now = 0
	frame += 1
