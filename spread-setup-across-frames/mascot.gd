class_name Mascot
extends Plush
## The team mascot, on the pitch in front of the stand: a plush in a striped shirt, a scarf and a bobble hat, keeping three balls in the air. It is there to be a frame
## counter you can see: a freeze in the set-up would stop it, and the juggling is driven by its own clock (not the engine's TIME), so a run repeats exactly.

const SCALE := 1.3
## Seconds between throws. A three-ball cascade throws one ball every beat, alternating hands, and each ball is in the air for two beats and in a hand for one.
const BEAT := 0.3
const BALL_RADIUS := 0.11
## How far above the hand a ball peaks, in metres.
const ARC_HEIGHT := 1.25
## Where a hand sits at rest, in the plush's own space, and how far it rises to throw and drops to catch.
const HAND_REST := Vector3(0.5, 0.64, 0.38)
const HAND_RISE := 0.1
const HAND_IN := 0.05
const BALL_COLOURS: Array[Color] = [Color("#ffd23f"), Color("#ff5a5f"), Color("#3bd5ff")]

## Emitted on every catch, for the soft tap.
signal caught

var clock := 0.0
var balls: Array[MeshInstance3D] = []
var beat_index := 0


func _dress() -> void:
	scale = Vector3.ONE * SCALE
	tint.set_shader_parameter(&"outfit", 3)
	tint.set_shader_parameter(&"jersey_a", Color("#e63946"))
	tint.set_shader_parameter(&"jersey_b", Color("#fff4e6"))
	tint.set_shader_parameter(&"rim_colour", Vector3(1.0, 0.85, 0.7))
	tint.set_shader_parameter(&"glow_scale", 0.7)
	tint.set_shader_parameter(&"rim_strength", 0.45)
	motion.arm_stretch = 1.5
	_scarf()
	_hat()
	for i in 3:
		var ball := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = BALL_RADIUS
		sphere.height = BALL_RADIUS * 2.0
		sphere.radial_segments = 24
		sphere.rings = 12
		ball.mesh = sphere
		var m := StandardMaterial3D.new()
		m.albedo_color = BALL_COLOURS[i]
		m.roughness = 0.35
		m.emission_enabled = true
		m.emission = BALL_COLOURS[i]
		m.emission_energy_multiplier = 0.6
		ball.material_override = m
		add_child(ball)
		balls.append(ball)
	reset_pose()


func _material(colour: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	return m


## A thick knitted scarf in the home colours: a ring round the neck and a tail over the chest. It rides on the head bone.
func _scarf() -> void:
	var holder := Node3D.new()
	add_child(holder)
	holder.position = Vector3(0.0, 0.56, 0.0)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.33
	torus.outer_radius = 0.5
	torus.rings = 40
	torus.ring_segments = 14
	ring.mesh = torus
	ring.scale = Vector3(0.9, 1.1, 0.74)
	ring.material_override = _material(Color("#e63946"))
	holder.add_child(ring)
	var stripe := MeshInstance3D.new()
	var band := TorusMesh.new()
	band.inner_radius = 0.34
	band.outer_radius = 0.515
	band.rings = 40
	band.ring_segments = 14
	stripe.mesh = band
	stripe.scale = Vector3(0.9, 0.3, 0.74)
	stripe.position.y = 0.0
	stripe.material_override = _material(Color("#fff4e6"))
	holder.add_child(stripe)
	var tail := MeshInstance3D.new()
	var strip := BoxMesh.new()
	strip.size = Vector3(0.2, 0.42, 0.07)
	tail.mesh = strip
	tail.position = Vector3(0.18, -0.2, 0.36)
	tail.rotation.z = deg_to_rad(-6.0)
	tail.material_override = _material(Color("#e63946"))
	holder.add_child(tail)
	var tail_stripe := MeshInstance3D.new()
	var strip_mesh := BoxMesh.new()
	strip_mesh.size = Vector3(0.205, 0.07, 0.075)
	tail_stripe.mesh = strip_mesh
	tail_stripe.position = Vector3(0.18, -0.26, 0.36)
	tail_stripe.rotation.z = deg_to_rad(-6.0)
	tail_stripe.material_override = _material(Color("#fff4e6"))
	holder.add_child(tail_stripe)
	motion.follow(&"DEF-head", holder)


## A big knitted bobble hat, red with a cream band and a cream bobble.
func _hat() -> void:
	var hat := Node3D.new()
	add_child(hat)
	hat.position = Vector3(0.0, 1.0, 0.0)
	hat.rotation.x = deg_to_rad(4.0)
	var crown := MeshInstance3D.new()
	var dome := SphereMesh.new()
	dome.radius = 0.4
	dome.height = 0.62
	dome.is_hemisphere = true
	dome.radial_segments = 40
	dome.rings = 14
	crown.mesh = dome
	crown.scale = Vector3(0.78, 1.0, 1.0)
	crown.material_override = _material(Color("#e63946"))
	hat.add_child(crown)
	var band := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.37
	torus.outer_radius = 0.44
	torus.rings = 40
	torus.ring_segments = 10
	band.mesh = torus
	band.scale = Vector3(0.78, 1.0, 1.0)
	band.position.y = 0.02
	band.material_override = _material(Color("#fff4e6"))
	hat.add_child(band)
	var bobble := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.13
	ball.height = 0.26
	ball.radial_segments = 24
	ball.rings = 12
	bobble.mesh = ball
	bobble.position = Vector3(0.0, 0.66, 0.0)
	bobble.material_override = _material(Color("#fff4e6"))
	hat.add_child(bobble)
	motion.follow(&"DEF-head", hat)


func reset_pose() -> void:
	clock = 0.0
	beat_index = 0
	motion.reset()
	motion.arm_stretch = 1.5
	motion.elbow_l = Vector3(0.9, -0.55, -0.1)
	motion.elbow_r = Vector3(-0.9, -0.55, -0.1)
	motion.look_yaw = 0.0
	motion.wide = 0.25
	mouth_now = Vector3(0.16, 0.05, 0.0)
	update_mouth()
	_place_balls()


## Where one hand is at time t: it rises and moves in to throw, and drops and goes out to catch. Side 0 is the plush's left hand, which throws on the even beats.
func hand_at(side: int, t: float) -> Vector3:
	var sign_x := 1.0 if side == 0 else -1.0
	var up := cos(PI * (t / BEAT - float(side)))
	return Vector3(sign_x * (HAND_REST.x - HAND_IN * up), HAND_REST.y + HAND_RISE * up, HAND_REST.z)


func _place_balls() -> void:
	var h := BEAT
	var current := floori(clock / h)
	for i in balls.size():
		# The ball's last throw: the latest beat that is its own (beats go to the balls in turn).
		var throw := current - posmod(current - i, 3)
		var age := clock - throw * h
		var from_side := posmod(throw, 2)
		var at: Vector3
		if age < 2.0 * h:
			var u := age / (2.0 * h)
			var p0 := hand_at(from_side, throw * h)
			var p1 := hand_at(1 - from_side, (throw + 2) * h)
			at = p0.lerp(p1, u) + Vector3(0.0, ARC_HEIGHT * 4.0 * u * (1.0 - u), 0.0)
		else:
			at = hand_at(1 - from_side, clock)
		balls[i].position = at + Vector3(0.0, BALL_RADIUS * 0.9, 0.05)


## One step of juggling.
func juggle(delta: float) -> void:
	clock += delta
	var beat := floori(clock / BEAT)
	if beat != beat_index:
		beat_index = beat
		caught.emit()
	motion.hand_l = hand_at(0, clock)
	motion.hand_r = hand_at(1, clock)
	motion.shift = Vector3(0.0, 0.012 * cos(PI * clock / BEAT), 0.0)
	motion.pitch = -4.0 + 3.0 * sin(PI * clock / BEAT)
	motion.tilt = 2.0 * sin(PI * clock / (2.0 * BEAT))
	var k := 1.0 - exp(-12.0 * delta)
	mouth_now = mouth_now.lerp(Vector3(0.17, 0.045, 0.0), k)
	update_mouth()
	_place_balls()
