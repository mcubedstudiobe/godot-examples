class_name Stand
extends Node3D
## The grandstand and the crowd that fills it. The stand itself (tiers, seats, hoardings, floodlights) is built before the show; the spectators are the set-up the
## SetupQueue spreads over frames. Every spectator is made by `seat()`: one job seats one spectator, and hands back the smaller jobs that dress it.

## How many spectators fill the stand, and how many sit in a row.
const SPECTATOR_COUNT := 300
const SEATS_PER_ROW := 20
@warning_ignore("integer_division")
const ROWS := SPECTATOR_COUNT / SEATS_PER_ROW
const SEAT_WIDTH := 0.62
## The depth of a row, and how much higher each row sits than the one in front.
const ROW_DEPTH := 0.6
const ROW_RISE := 0.62
## Where the front row sits, in metres from the middle of the pitch.
const FRONT_Z := -9.0
## The two scarf colours of the home and the away side, for each scene (the scene changes when the match does).
const TEAMS := [
	[[Color("#e63946"), Color("#fff4e6")], [Color("#ffc233"), Color("#1d2433")]],
	[[Color("#2f6df6"), Color("#fff4e6")], [Color("#ff8a2b"), Color("#fff4e6")]],
]
const HOARDING := [[Color("#e63946"), Color("#fff4e6")], [Color("#2f6df6"), Color("#ffc233")]]

## What a frame of all-at-once set-up cost: the time it took, the jobs it ran, and none waiting.
signal work_done(usec: int, ran: int, left: int)

var kit: Spectator.Kit
var crowd := Node3D.new()
var clock := 0.0
var scene := 0
var seated := 0
var hoarding_materials: Array[StandardMaterial3D] = []


func _ready() -> void:
	kit = Spectator.Kit.new()
	add_child(crowd)
	_tiers()
	_seat_plates()
	_hoarding()
	_floodlights()
	apply_scene(0)


@warning_ignore("integer_division")
func seat_at(index: int) -> Transform3D:
	var row := index / SEATS_PER_ROW
	var column := index % SEATS_PER_ROW
	var x := (column - (SEATS_PER_ROW - 1) / 2.0) * SEAT_WIDTH
	return Transform3D(Basis.IDENTITY, Vector3(x, row * ROW_RISE + 0.28, FRONT_Z - row * ROW_DEPTH))


## One job seats one spectator. It hands back the smaller jobs that finish dressing it: they go to the front of the queue, so a spectator is complete before the next one starts.
func seat(index: int, scene_id: int) -> Array:
	var spectator := Spectator.new()
	spectator.appear(self, seat_at(index), index, scene_id)
	seated += 1
	var colours := team_colours(index, scene_id)
	var steps: Array[Callable] = [spectator.pose, spectator.put_on_hat.bind(self, colours), spectator.knit_scarf.bind(colours)]
	return steps


## A big job: one row. It does nothing itself but hand back its seats.
func row(row_index: int, scene_id: int) -> Array:
	var seats: Array[Callable] = []
	for column in SEATS_PER_ROW:
		seats.append(seat.bind(row_index * SEATS_PER_ROW + column, scene_id))
	return seats


func team_colours(index: int, scene_id: int) -> Array[Color]:
	var teams: Array = TEAMS[scene_id % TEAMS.size()]
	var pair: Array = teams[0] if Spectator.hash_of(index, 10) % 10 < 7 else teams[1]
	var colours: Array[Color] = [pair[0], pair[1]]
	return colours


## The wrong version: every spectator seated in one frame. Returns how long the frame's set-up took.
func spawn_all(scene_id: int) -> void:
	clear()
	var start := Time.get_ticks_usec()
	var ran := 0
	for index in SPECTATOR_COUNT:
		ran += _run_now(seat.bind(index, scene_id))
	work_done.emit(Time.get_ticks_usec() - start, ran, 0)


## One spectator, in the middle of the front row, seated right now: what a single one costs.
@warning_ignore("integer_division")
func spawn_one(scene_id: int) -> void:
	clear()
	var start := Time.get_ticks_usec()
	var ran := _run_now(seat.bind(SEATS_PER_ROW / 2, scene_id))
	work_done.emit(Time.get_ticks_usec() - start, ran, 0)


## Run a job and everything it hands back, right now.
func _run_now(job: Callable) -> int:
	var ran := 1
	var smaller: Variant = job.call()
	if smaller is Array:
		for next: Callable in smaller:
			ran += _run_now(next)
	return ran


## Before the show: seat one spectator where nobody can see it for a few frames, so the shaders and textures a spectator needs are ready and the first real frame of
## set-up is not charged for them. (Shader warm-up is a lesson of its own and is left out here.)
func warm_up() -> void:
	for index in 6:
		_run_now(seat.bind(index, 0))
	for spectator in crowd.get_children():
		(spectator as Spectator).unseat()
	for i in 4:
		await get_tree().process_frame
	clear()


func clear() -> void:
	for spectator in crowd.get_children():
		crowd.remove_child(spectator)
		spectator.queue_free()
	seated = 0


## The match changed: the scarves and the hoardings are the new sides'.
func apply_scene(scene_id: int) -> void:
	scene = scene_id
	var colours: Array = HOARDING[scene_id % HOARDING.size()]
	for i in hoarding_materials.size():
		hoarding_materials[i].albedo_color = colours[i % 2]


func _process(delta: float) -> void:
	clock += delta
	RenderingServer.global_shader_parameter_set(&"crowd_clock", clock)


func _material(colour: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.metallic = metal
	return m


func _box(size: Vector3, at: Vector3, material: Material, parent: Node = self) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = at
	instance.material_override = material
	parent.add_child(instance)
	return instance


## The concrete tiers, each a step higher and a row further back, with a pale lip on the front of every step and a wall behind the top row.
func _tiers() -> void:
	var concrete := _material(Color("#4b5468"), 0.9)
	var lip := _material(Color("#8c94a8"), 0.85)
	var width := SEATS_PER_ROW * SEAT_WIDTH + 1.4
	for r in ROWS:
		var top := r * ROW_RISE + 0.28
		var z := FRONT_Z - r * ROW_DEPTH
		_box(Vector3(width, top, ROW_DEPTH), Vector3(0.0, top / 2.0, z), concrete)
		_box(Vector3(width, 0.06, 0.1), Vector3(0.0, top + 0.03, z + ROW_DEPTH / 2.0 - 0.05), lip)
	var back := _material(Color("#2a3042"), 0.95)
	var wall_top := ROWS * ROW_RISE + 3.0
	_box(Vector3(width, wall_top, 0.4), Vector3(0.0, wall_top / 2.0, FRONT_Z - ROWS * ROW_DEPTH - 0.1), back)
	for side in [-1.0, 1.0]:
		_box(Vector3(0.3, 1.2, ROWS * ROW_DEPTH + 0.6), Vector3(side * (width / 2.0 + 0.1), 0.6, FRONT_Z - ROWS * ROW_DEPTH / 2.0 + 0.4), back)


## One seat back per spectator, in a single MultiMesh with its own colour each.
@warning_ignore("integer_division")
func _seat_plates() -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.5, 0.42, 0.08)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.7
	mesh.material = material
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = mesh
	multi.instance_count = SPECTATOR_COUNT
	var palette := [Color("#2b3550"), Color("#39446a"), Color("#2b3550"), Color("#4a3a5e")]
	for index in SPECTATOR_COUNT:
		var at := seat_at(index)
		multi.set_instance_transform(index, Transform3D(Basis.IDENTITY, at.origin + Vector3(0.0, 0.36, -0.36)))
		multi.set_instance_color(index, palette[(index / SEATS_PER_ROW + index) % palette.size()])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	add_child(instance)


## A low wall of hoarding between the pitch and the stand: plain coloured panels.
func _hoarding() -> void:
	var panels := 12
	var width := SEATS_PER_ROW * SEAT_WIDTH + 1.4
	for i in 2:
		hoarding_materials.append(_material(Color.WHITE, 0.55))
	for i in panels:
		var w := width / panels
		_box(Vector3(w - 0.04, 0.9, 0.12), Vector3((i + 0.5) * w - width / 2.0, 0.45, FRONT_Z + 2.4), hoarding_materials[i % 2])


## Four masts at the corners of the stand, each with a bank of lamps.
func _floodlights() -> void:
	var steel := _material(Color("#6a7388"), 0.5, 0.6)
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = Color("#fff3d6")
	lamp.emission_enabled = true
	lamp.emission = Color("#ffe9b8")
	lamp.emission_energy_multiplier = 4.0
	for x in [-9.2, 9.2]:
		for z in [FRONT_Z + 1.0, FRONT_Z - ROWS * ROW_DEPTH - 1.2]:
			var mast := Node3D.new()
			mast.position = Vector3(x, 0.0, z)
			add_child(mast)
			_box(Vector3(0.28, 17.0, 0.28), Vector3(0.0, 8.5, 0.0), steel, mast)
			var head := _box(Vector3(3.4, 2.2, 0.3), Vector3(0.0, 17.4, 0.0), steel, mast)
			head.rotation.y = deg_to_rad(-signf(x) * 28.0)
			for row_i in 3:
				for col_i in 4:
					_box(Vector3(0.62, 0.52, 0.06), Vector3(-1.2 + col_i * 0.8, 0.7 - row_i * 0.7, 0.18), lamp, head)
