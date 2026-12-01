class_name Motes
extends MultiMeshInstance3D
## Soft glowing motes, positioned by code from a seeded random generator, so a run is the same every time. They live on the
## game's clock (`_process` with the engine's scaled delta), so they slow with the world in step three, and they keep
## flowing while the tree is held.
##
##   INWARD  the charge: motes start on a shell round the caster and flow in to the staff's orb, quickening as they go
##   BURST   a spray of sparks thrown out from a point and falling under a little gravity

enum Mode { INWARD, BURST }

const GLOW_SHADER := preload("res://glow.gdshader")

@export var mode: Mode = Mode.INWARD
@export var count := 150
@export var mote_size := 0.06
@export var shell_radius := 1.9
@export var cycle_seconds := 0.9
@export var colour_a := Color(1.0, 0.82, 0.4)
@export var colour_b := Color(0.75, 0.55, 1.0)
@export var seed_value := 20261201
## The shell the motes start on is centred here, and they flow to `target`.
var centre := Vector3.ZERO
var target := Vector3.ZERO
## 0 to 1: the share of the motes that are out, and how bright they are.
var intensity := 0.0
var clock := 0.0
var burst_age := -1.0
var burst_seconds := 0.5
var dirs: Array[Vector3] = []
var phases: Array[float] = []
var speeds: Array[float] = []
var tints: Array[Color] = []
var swirl: Array[float] = []
## The last frame's mean distance of the visible motes from the target, and the mean change in it (negative: flowing in).
var mean_radius := 0.0
var mean_radial_speed := 0.0
## How many of the visible motes moved closer to the target this frame (all of them, while the charge flows).
var closing_count := 0
var visible_count := 0
var last_distance: Array[float] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in count:
		# A seeded spread over a sphere: evenly in height, random round.
		var y := rng.randf_range(-0.9, 1.0)
		var a := rng.randf_range(0.0, TAU)
		var r := sqrt(1.0 - y * y)
		dirs.append(Vector3(cos(a) * r, y, sin(a) * r))
		phases.append(rng.randf())
		speeds.append(rng.randf_range(0.8, 1.25))
		tints.append(colour_a.lerp(colour_b, rng.randf()))
		swirl.append(rng.randf_range(0.6, 1.6))
		last_distance.append(-1.0)
	var mat := ShaderMaterial.new()
	mat.shader = GLOW_SHADER
	mat.set_shader_parameter(&"brightness", 0.85 if mode == Mode.INWARD else 1.1)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = mat
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.use_custom_data = true
	multi.mesh = quad
	multi.instance_count = count
	multimesh = multi
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-8.0, -2.0, -8.0), Vector3(16.0, 8.0, 16.0))
	for i in count:
		multi.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, 0.0))
	_hide_all()


func reset() -> void:
	intensity = 0.0
	clock = 0.0
	burst_age = -1.0
	_hide_all()


func _hide_all() -> void:
	for i in count:
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
	visible_count = 0
	mean_radius = 0.0
	mean_radial_speed = 0.0
	closing_count = 0
	for i in count:
		last_distance[i] = -1.0


## Throw a spray of sparks out from `at`.
func burst(at: Vector3, seconds: float) -> void:
	centre = at
	burst_age = 0.0
	burst_seconds = seconds


func _process(delta: float) -> void:
	if mode == Mode.INWARD:
		_flow(delta)
	else:
		_spray(delta)


func _flow(delta: float) -> void:
	if intensity <= 0.001:
		if visible_count > 0:
			_hide_all()
		return
	clock += delta
	var total := 0.0
	var shown := 0
	var closing := 0
	var speed_sum := 0.0
	var speed_n := 0
	for i in count:
		# This mote's place in its cycle: 0 on the shell, 1 at the target. It speeds up as it nears the orb.
		var s := fposmod(phases[i] + clock * speeds[i] / cycle_seconds, 1.0)
		var along := pow(s, 1.7)
		var wanted := float(i) / float(count)
		if wanted > intensity:
			multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
			last_distance[i] = -1.0
			continue
		var start := centre + dirs[i] * shell_radius
		# A little swirl round the vertical as it comes in, so the stream curls instead of running straight.
		var spiral := Basis(Vector3.UP, swirl[i] * along * 1.4)
		var offset := spiral * (start - target) * (1.0 - along)
		var at := target + offset
		var fade := smoothstep(0.0, 0.12, s) * (1.0 - smoothstep(0.88, 1.0, s))
		var size := mote_size * (0.6 + 0.9 * fade)
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), at))
		multimesh.set_instance_color(i, tints[i] * (0.35 + 0.65 * fade) * intensity)
		var dist := at.distance_to(target)
		total += dist
		shown += 1
		# A mote that wrapped round to the shell this frame is a new one, not one moving outward.
		if last_distance[i] >= 0.0 and s > 0.02:
			var change := dist - last_distance[i]
			speed_sum += change / maxf(delta, 0.0001)
			speed_n += 1
			if change < 0.0:
				closing += 1
		last_distance[i] = dist
	visible_count = shown
	closing_count = closing
	mean_radius = total / maxf(shown, 1)
	mean_radial_speed = speed_sum / maxf(speed_n, 1)


func _spray(delta: float) -> void:
	if burst_age < 0.0:
		return
	burst_age += delta
	if burst_age > burst_seconds:
		burst_age = -1.0
		_hide_all()
		return
	var t := burst_age
	var life := t / burst_seconds
	for i in count:
		var d := dirs[i]
		var v := 1.6 + 1.6 * speeds[i]
		var at := centre + d * v * t * (1.0 - 0.35 * life) + Vector3(0.0, -1.4 * t * t, 0.0)
		var fade := 1.0 - life
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * mote_size * (0.4 + 0.8 * fade)), at))
		multimesh.set_instance_color(i, tints[i] * fade * 1.3)
