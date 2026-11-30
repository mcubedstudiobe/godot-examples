class_name Loot
extends Node3D
## The whole lesson, in one script. Four steps, each one switched on by the demo's stage:
##   1 a magnet: an Area3D around the player. A pickup that enters it lifts, wobbles, then flies
##     to the player, a little faster every frame;
##   2 a copy of the pickup flies across the screen to the counter, from its place on screen;
##   3 a rising scale: pickups close together play notes that climb a scale, and a Timer sends the
##     scale back to the bottom after a gap;
##   4 the counter puffs up and settles on every pickup.
## At stage 0 none of that exists: touch a coin and it is gone, in silence.

signal collected(pickup: Pickup, step: int)

# Step 1: the magnet.
const MAGNET_RADIUS := 2.6
const TOUCH_RADIUS := 0.75
const COLLECT_DISTANCE := 0.5
const AIM_HEIGHT := 0.75
const LIFT_HEIGHT := 0.6
const LIFT_SECONDS := 0.22
const WOBBLE_SECONDS := 0.4
const WOBBLE_DEGREES := 34.0
const WOBBLE_SWINGS := 3.0
const HOME_START_SPEED := 0.8
const HOME_ACCELERATION := 12.0
# Step 2: the copy that flies to the counter.
const FLY_SECONDS := 0.55
# Step 3: the scale. Semitones above the recording's own pitch, one octave of a major scale.
const SCALE_SEMITONES: Array[int] = [0, 2, 4, 5, 7, 9, 11, 12]
const STREAK_SECONDS := 0.85
const NOTE_PLAYERS := 8
const NOTE_VOLUME_DB := -3.0
# Looks.
const SPIN_DEGREES := 130.0
const BOB_METRES := 0.05
const DOT_COUNT := 160
const DOT_SECONDS := 0.28
const NOTE := preload("res://sounds/pluck.wav")
const DOT_SHADER := preload("res://dot.gdshader")
const AURA_SHADER := preload("res://aura.gdshader")

var stage := 0
var runner: Runner
var camera: Camera3D
var hud: Hud
var magnet := Area3D.new()
var magnet_shape := SphereShape3D.new()
var aura := MeshInstance3D.new()
var pickups: Array[Pickup] = []
var streak := 0
var streak_timer := Timer.new()
var players: Array[AudioStreamPlayer] = []
var next_player := 0
var age := 0.0
var dots: Array[MeshInstance3D] = []
var dot_life: Array[float] = []
var next_dot := 0
## A record of what happened, for the capture's logs: (pickup index, speed) of every homing pickup this frame.
var homing_speeds: Array = []


func setup(player: Runner, view: Camera3D, counter: Hud) -> void:
	runner = player
	camera = view
	hud = counter
	# The magnet: a sphere that detects other Area3Ds. Pickups sit on their own collision layer.
	magnet.collision_layer = 0
	magnet.collision_mask = 1 << 1
	magnet.monitoring = true
	magnet.monitorable = false
	magnet.position = Vector3(0.0, AIM_HEIGHT, 0.0)
	var shape := CollisionShape3D.new()
	shape.shape = magnet_shape
	magnet.add_child(shape)
	runner.add_child(magnet)
	magnet.area_entered.connect(_on_magnet_entered)
	var ring := QuadMesh.new()
	ring.orientation = PlaneMesh.FACE_Y
	ring.size = Vector2.ONE * MAGNET_RADIUS * 2.0 / 0.9
	aura.mesh = ring
	var aura_mat := ShaderMaterial.new()
	aura_mat.shader = AURA_SHADER
	aura.material_override = aura_mat
	aura.position = Vector3(0.0, 0.05, 0.0)
	aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	runner.add_child(aura)
	# The scale's Timer: every pickup restarts it, and when it runs out the scale starts over.
	streak_timer.one_shot = true
	streak_timer.process_callback = Timer.TIMER_PROCESS_PHYSICS
	streak_timer.timeout.connect(_on_streak_timeout)
	add_child(streak_timer)
	for i in NOTE_PLAYERS:
		var p := AudioStreamPlayer.new()
		p.stream = NOTE
		p.volume_db = NOTE_VOLUME_DB
		add_child(p)
		players.append(p)
	var dot_mesh := QuadMesh.new()
	dot_mesh.size = Vector2.ONE * 0.34
	var dot_mat := ShaderMaterial.new()
	dot_mat.shader = DOT_SHADER
	for i in DOT_COUNT:
		var d := MeshInstance3D.new()
		d.mesh = dot_mesh
		d.material_override = dot_mat
		d.visible = false
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.top_level = true
		add_child(d)
		dots.append(d)
		dot_life.append(0.0)


## Start over at a stage: every pickup back where it lay, the scale at the bottom.
func reset(new_stage: int) -> void:
	stage = new_stage
	for p in pickups:
		p.queue_free()
	pickups.clear()
	var phase_rng := RandomNumberGenerator.new()
	phase_rng.seed = 1234
	for entry in Trail.layout():
		var p := Props.make(int(entry["gem"]), phase_rng.randf() * 3.0)
		p.last = bool(entry["last"])
		p.home = Trail.place(float(entry["along"]), float(entry["across"])) + Vector3(0.0, Trail.HOVER, 0.0)
		add_child(p)
		p.position = p.home
		if p.last:
			p.visual.scale = Vector3.ONE * 1.35
		pickups.append(p)
	magnet_shape.radius = MAGNET_RADIUS if stage >= 1 else TOUCH_RADIUS
	aura.visible = stage >= 1
	streak = 0
	streak_timer.stop()
	age = 0.0
	for i in DOT_COUNT:
		dot_life[i] = 0.0
		dots[i].visible = false
	for player in players:
		player.stop()
	hud.reset()


func _on_magnet_entered(area: Area3D) -> void:
	var p := area as Pickup
	if p == null or p.state != Pickup.State.LYING:
		return
	if stage >= 1:
		p.state = Pickup.State.LIFTING
		p.clock = 0.0
	else:
		_collect(p)


## Advance every pickup by one tick.
func step(delta: float) -> void:
	age += delta
	homing_speeds.clear()
	for i in pickups.size():
		var p := pickups[i]
		match p.state:
			Pickup.State.LYING:
				p.position.y = p.home.y + BOB_METRES * sin(age * 2.4 + p.phase)
				p.visual.rotation_degrees.y = age * SPIN_DEGREES + p.phase * 57.0
			Pickup.State.LIFTING:
				p.clock += delta
				var t := clampf(p.clock / LIFT_SECONDS, 0.0, 1.0)
				p.position.y = p.home.y + LIFT_HEIGHT * (1.0 - (1.0 - t) * (1.0 - t))
				p.visual.rotation_degrees.y = age * SPIN_DEGREES * 3.0 + p.phase * 57.0
				_charge(p, t)
				if t >= 1.0:
					p.state = Pickup.State.WOBBLING
					p.clock = 0.0
			Pickup.State.WOBBLING:
				p.clock += delta
				var w := clampf(p.clock / WOBBLE_SECONDS, 0.0, 1.0)
				var swing := sin(w * TAU * WOBBLE_SWINGS) * (1.0 - w)
				p.position.y = p.home.y + LIFT_HEIGHT
				p.visual.rotation_degrees = Vector3(0.0, age * SPIN_DEGREES * 3.0 + p.phase * 57.0, swing * WOBBLE_DEGREES)
				p.visual.position.x = swing * 0.07
				_charge(p, 1.0)
				if w >= 1.0:
					p.state = Pickup.State.HOMING
					p.speed = HOME_START_SPEED
					p.visual.position.x = 0.0
			Pickup.State.HOMING:
				# Faster every frame: the speed grows by a fixed amount each tick, so the flight
				# starts slowly and ends fast. A fixed-fraction lerp would slow down as it arrived.
				p.speed += HOME_ACCELERATION * delta
				var to_player := runner.global_position + Vector3(0.0, AIM_HEIGHT, 0.0) - p.global_position
				var step := p.speed * delta
				p.visual.rotation_degrees.y = age * SPIN_DEGREES * 3.0 + p.phase * 57.0
				p.visual.rotation_degrees.z = 0.0
				_spark(p.global_position)
				homing_speeds.append([i, p.speed])
				if to_player.length() <= maxf(step, COLLECT_DISTANCE):
					_collect(p)
				else:
					p.global_position += to_player.normalized() * step
		if p.state != Pickup.State.GONE:
			p.shadow.global_position = Vector3(p.global_position.x, 0.03, p.global_position.z)
			var height := clampf(p.global_position.y - Trail.HOVER + 0.4, 0.0, 3.0)
			(p.shadow.material_override as ShaderMaterial).set_shader_parameter(&"strength", 0.5 / (1.0 + height * 1.6))
	for i in DOT_COUNT:
		if dot_life[i] > 0.0:
			dot_life[i] = maxf(dot_life[i] - delta / DOT_SECONDS, 0.0)
			dots[i].set_instance_shader_parameter(&"life", dot_life[i])
			dots[i].visible = dot_life[i] > 0.0


## A magnetised pickup burns brighter and swells.
func _charge(p: Pickup, amount: float) -> void:
	p.body_material.set_shader_parameter(&"charge", amount)
	var size := 1.35 if p.last else 1.0
	p.visual.scale = Vector3.ONE * size * (1.0 + 0.28 * amount)


func _spark(at: Vector3) -> void:
	var d := dots[next_dot]
	d.global_position = at
	dot_life[next_dot] = 1.0
	d.set_instance_shader_parameter(&"life", 1.0)
	d.visible = true
	next_dot = (next_dot + 1) % DOT_COUNT


## The pickup reaches the player (or is touched, at stage 0).
func _collect(p: Pickup) -> void:
	p.state = Pickup.State.GONE
	p.visible = false
	p.shadow.visible = false
	p.set_deferred(&"monitorable", false)
	var screen := camera.unproject_position(p.global_position)
	var edge := camera.unproject_position(p.global_position + camera.global_basis.x * Props.COIN_RADIUS)
	var step := -1
	if stage >= 3:
		step = _play_next_note()
	if stage >= 2:
		hud.fly(screen, absf(edge.x - screen.x) * 1.15, p.gem, FLY_SECONDS, _land.bind(p.value()))
	else:
		_land(p.value())
	collected.emit(p, step)


## Step 3: play the next note of the scale and restart the countdown to the next reset.
func _play_next_note() -> int:
	streak_timer.start(STREAK_SECONDS)
	var step := mini(streak, SCALE_SEMITONES.size() - 1)
	var player := players[next_player]
	next_player = (next_player + 1) % NOTE_PLAYERS
	player.pitch_scale = pow(2.0, SCALE_SEMITONES[step] / 12.0)
	player.play()
	streak += 1
	return step


func _on_streak_timeout() -> void:
	streak = 0


## The counter takes the value. At stage 4 it also puffs up.
func _land(amount: int) -> void:
	hud.set_value(hud.value + amount)
	if stage >= 4:
		hud.puff()
