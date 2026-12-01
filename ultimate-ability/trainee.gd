class_name Trainee
extends Plush
## A plush trainee in padded armour, a padded cap and a small wooden shield in its left paw. It reacts to the situation and
## never dances:
##
##   idle     a wary stance that watches the caster; one trainee, the bored one, never looks up from its feet
##   plain    the ordinary cast: a small flinch, and the bored one does not even blink at it
##   huddle   as the charge builds (`fear`, 0 to 1) the shield comes up, the body crouches behind it and the head peeks out
##   blown    the release throws it onto its back, its cap flying off, and it lies there dazed
##   sit up   it sits up, still dazed, with a few stars going round
##
## The trainees run on the world's clock, so they slow down with the world in step three, unlike the caster.

signal landed
signal sat_up

enum State { IDLE, FLINCH, BLOWN, LYING, SITTING, DAZED }

const FLINCH_SECONDS := 0.5
## Being blown: how long the flight to the ground takes, how far back it goes and how high it hops, and the angle it ends up at.
const FLIGHT_SECONDS := 0.46
const BLOW_DISTANCE := 1.0
const BLOW_HOP := 0.42
const LYING_ANGLE := -92.0
const SIT_ANGLE := -34.0
const LIE_SECONDS := 0.9
const SIT_UP_SECONDS := 0.85
## Where the body turns when it falls, in its own space (the middle of its ball).
const PIVOT := Vector3(0.0, 0.5, 0.0)
const SHIELD_REST := Vector3(0.36, 0.5, 0.2)
const SHIELD_UP := Vector3(0.22, 0.78, 0.5)
const HAND_R_REST := Vector3(-0.4, 0.52, 0.14)
const POSE_RATE := 10.0
const GRAVITY := 9.8
const CAP_SIZE := 1.0

var index := 0
var bored := false
var state := State.IDLE
var timer := 0.0
var clock := 0.0
var home := Vector3.ZERO
var yaw := 0.0
## The yaw it stands at, set by `place()`: a reset puts it back, so a blow that spun it round does not carry into the next cast.
var rest_yaw := 0.0
var away := Vector3.RIGHT
## How many times BLOW_DISTANCE the blow carries it, and the yaw (radians) it ends up facing: a blown plush tumbles round on the way.
var reach := 1.0
var stand_yaw := 0.0
var lying_yaw := 0.0
## Seconds into the huddle's peek cycle is clock + peek_phase.
var peek_phase := 0.0
## 0 to 1: how scared it is of the charge. Set by the lesson from the gather's progress.
var fear := 0.0
var fall := 0.0
var slide := Vector3.ZERO
var hop := 0.0
var shield: Node3D
var cap: Node3D
var cap_velocity := Vector3.ZERO
var cap_spin := Vector3.ZERO
var cap_flying := false
var cap_bounces := 0
var stars: Array[MeshInstance3D] = []
var dazed_blend := 0.0
var cap_colour := Color("#6e4a2a")
var armour_colour := Color("#2e6f78")
var plume_colour := Color("#d94a3a")
var goal_hand_l := SHIELD_REST
var goal_hand_r := HAND_R_REST
var goal_lean := 0.0
var goal_shift := Vector3.ZERO
var goal_pitch := 0.0
var goal_lid := 0.0
var goal_wide := 0.0
var goal_look := 0.0
var goal_tilt := 0.0
var goal_mouth := Vector3.ZERO
var goal_strain := 0.0
var goal_stretch := PlushMotion.REACH_STRETCH
var sprite_clock := 0.0
## A little taller or shorter than its neighbours.
var scale_factor := 1.0


func setup(slot: int, look_dir: float) -> Trainee:
	index = slot
	bored = slot == 1
	peek_phase = float(slot) * 1.7
	goal_look = look_dir
	return self


func _dress() -> void:
	tint.set_shader_parameter(&"outfit", 2)
	tint.set_shader_parameter(&"cloth", armour_colour)
	tint.set_shader_parameter(&"cloth_light", armour_colour.lightened(0.3))
	tint.set_shader_parameter(&"trim", Color("#e8d9a6"))
	tint.set_shader_parameter(&"rim_colour", Color(1.0, 0.6, 0.4))
	motion.thumb_l = Vector3.UP
	motion.thumb_r = Vector3.UP
	motion.elbow_l = Vector3(0.6, -1.0, -0.4)
	motion.elbow_r = Vector3(-0.6, -1.0, -0.4)
	_make_shield()
	_make_cap()
	_make_stars()
	reset_pose()


## Where it stands and which way its body faces. `facing` is the yaw in degrees.
func place(at: Vector3, facing: float) -> void:
	home = at
	rest_yaw = deg_to_rad(facing)
	reset_pose()


func reset_pose() -> void:
	yaw = rest_yaw
	state = State.IDLE
	timer = 0.0
	clock = 0.0
	fear = 0.0
	fall = 0.0
	hop = 0.0
	slide = Vector3.ZERO
	dazed_blend = 0.0
	cap_flying = false
	cap_bounces = 0
	cap_velocity = Vector3.ZERO
	goal_hand_l = SHIELD_REST
	goal_hand_r = HAND_R_REST
	goal_lean = 0.0
	goal_shift = Vector3.ZERO
	goal_pitch = 0.0
	goal_lid = 0.0
	goal_wide = 0.0
	goal_tilt = 0.0
	goal_mouth = Vector3.ZERO
	goal_strain = 0.0
	goal_stretch = PlushMotion.REACH_STRETCH
	motion.reset()
	motion.hand_l = SHIELD_REST
	motion.hand_r = HAND_R_REST
	motion.look_yaw = goal_look
	mouth_now = Vector3.ZERO
	update_mouth()
	if cap != null:
		_seat_cap()
	for star in stars:
		star.visible = false
	_place()


## The plush's own transform: the way it faces, the slide and hop of a blow, and the fall about its middle.
func _place() -> void:
	var facing := Basis(Vector3.UP, yaw)
	var tip := Basis(Vector3.RIGHT, deg_to_rad(fall))
	var basis := facing * tip
	var origin := home + slide + Vector3(0.0, hop, 0.0) + facing * (PIVOT - tip * PIVOT)
	transform = Transform3D(basis.scaled(Vector3.ONE * scale_factor), origin)


## The ordinary cast: a small flinch.
func flinch() -> void:
	if state == State.IDLE and not bored:
		state = State.FLINCH
		timer = 0.0


## The release: the blow throws it away from the caster, `delay` seconds from now.
func blow(delay: float, direction: Vector3, lying_degrees: float) -> void:
	away = direction.normalized()
	reach = direction.length()
	stand_yaw = yaw
	lying_yaw = deg_to_rad(lying_degrees)
	state = State.BLOWN
	timer = -delay


## The ordinary release: a short stagger back, not a fall.
func stagger() -> void:
	if state == State.IDLE or state == State.FLINCH:
		state = State.FLINCH
		timer = 0.0


## Advance by `delta`, which the engine's time scale has already shrunk: the trainees slow with the world.
func step(delta: float) -> void:
	clock += delta
	timer += delta
	sprite_clock += delta
	match state:
		State.IDLE:
			_idle()
		State.FLINCH:
			_flinch()
		State.BLOWN:
			_blown(delta)
		State.LYING:
			_lying()
		State.SITTING:
			_sitting()
		State.DAZED:
			_dazed()
	var k := 1.0 - exp(-POSE_RATE * delta)
	motion.hand_l = motion.hand_l.lerp(goal_hand_l, k)
	motion.hand_r = motion.hand_r.lerp(goal_hand_r, k)
	motion.lean = lerpf(motion.lean, goal_lean, k)
	motion.shift = motion.shift.lerp(goal_shift, k)
	motion.pitch = lerpf(motion.pitch, goal_pitch, k)
	motion.lid = lerpf(motion.lid, goal_lid, k)
	motion.wide = lerpf(motion.wide, goal_wide, k)
	motion.tilt = lerpf(motion.tilt, goal_tilt, k)
	motion.look_yaw = lerpf(motion.look_yaw, goal_look, k)
	motion.strain = lerpf(motion.strain, goal_strain, k)
	motion.arm_stretch = lerpf(motion.arm_stretch, goal_stretch, k)
	mouth_now = mouth_now.lerp(goal_mouth, 1.0 - exp(-14.0 * delta))
	update_mouth()
	_place()
	_step_cap(delta)
	_step_stars()


## The wary stance. Fear raises the shield and crouches the body behind it, and the head peeks out over the rim: it comes up
## to look for a moment, then ducks. The bored trainee keeps its eyes on its feet until the very end.
func _idle() -> void:
	var sway := sin(clock * 1.3 + float(index) * 2.0)
	goal_look = look_toward_caster
	goal_hand_r = HAND_R_REST
	goal_strain = 0.0
	goal_mouth = Vector3.ZERO
	goal_wide = 0.0
	goal_tilt = 1.5 * sway
	if bored and fear < 0.05:
		# It never looks up: head down on its feet, lids half shut, rocking, and a long yawn now and then.
		goal_pitch = 26.0
		goal_lid = 0.4
		goal_look = look_toward_caster * 0.2
		goal_hand_l = SHIELD_REST + Vector3(0.0, -0.1, 0.0)
		goal_lean = 3.0 * sway
		goal_shift = Vector3(0.012 * sway, 0.0, 0.0)
		var yawn := fposmod(clock, 5.5)
		if yawn > 3.2 and yawn < 4.5:
			var y := sin((yawn - 3.2) / 1.3 * PI)
			goal_mouth = Vector3(0.6, 0.3 * y, 0.5)
			goal_pitch = 26.0 - 10.0 * y
		return
	var huddle := smoothstep(0.0, 1.0, fear)
	# A peek: the head lifts over the rim for a part of every cycle (each trainee on its own beat), and wide eyes show.
	var cycle := fposmod(clock * 0.85 + peek_phase, 1.0)
	var peeking := smoothstep(0.1, 0.25, cycle) * (1.0 - smoothstep(0.55, 0.7, cycle)) * huddle
	goal_hand_l = SHIELD_REST.lerp(SHIELD_UP, huddle)
	goal_shift = Vector3(0.0, -0.16 * huddle + 0.1 * peeking, -0.05 * huddle)
	goal_lean = lerpf(2.0 * sway, -10.0, huddle)
	goal_pitch = lerpf(-8.0, 12.0, huddle) - 14.0 * peeking
	goal_lid = lerpf(0.05, 0.0, huddle)
	goal_wide = huddle * (0.45 + 0.5 * peeking)
	goal_strain = 0.5 * huddle
	goal_mouth = Vector3(0.4, 0.1, 0.0) * huddle * (1.0 - peeking)
	if bored:
		goal_pitch = lerpf(26.0, goal_pitch, smoothstep(0.05, 0.4, fear))
		goal_lid = lerpf(0.4, goal_lid, smoothstep(0.05, 0.4, fear))


var look_toward_caster := 0.0


func _flinch() -> void:
	var t := clampf(timer / FLINCH_SECONDS, 0.0, 1.0)
	var jolt := sin(t * PI)
	goal_lean = -7.0 * jolt
	goal_shift = Vector3(0.0, 0.0, -0.05 * jolt)
	goal_hand_l = SHIELD_REST.lerp(SHIELD_UP, 0.6 * jolt)
	goal_wide = 0.5 * jolt
	goal_pitch = 6.0 * jolt
	goal_look = look_toward_caster
	if timer >= FLINCH_SECONDS:
		state = State.IDLE
		timer = 0.0


## In the air: back and up in an arc, over onto its back, the cap flying off the head, and the arms flung wide.
func _blown(delta: float) -> void:
	if timer < 0.0:
		_idle()
		return
	var t := clampf(timer / FLIGHT_SECONDS, 0.0, 1.0)
	var ease_out := 1.0 - pow(1.0 - t, 2.0)
	slide = away * BLOW_DISTANCE * reach * ease_out
	yaw = lerp_angle(stand_yaw, lying_yaw, ease_out)
	hop = BLOW_HOP * 4.0 * t * (1.0 - t)
	fall = LYING_ANGLE * smoothstep(0.0, 1.0, t)
	goal_hand_l = Vector3(0.7, 0.9, 0.3)
	goal_hand_r = Vector3(-0.7, 0.9, 0.3)
	goal_stretch = 2.6
	goal_wide = 1.0
	goal_mouth = Vector3(0.7, 0.4, 0.4)
	goal_pitch = -8.0
	goal_look = 0.0
	goal_strain = 0.0
	goal_lean = 0.0
	goal_shift = Vector3.ZERO
	if not cap_flying and cap_bounces == 0:
		_throw_cap(delta)
	if timer >= FLIGHT_SECONDS:
		hop = 0.0
		state = State.LYING
		timer = 0.0
		landed.emit()


func _lying() -> void:
	# On its back for a moment: eyes wide at the sky, then lids heavy as the dizziness sets in.
	var t := clampf(timer / LIE_SECONDS, 0.0, 1.0)
	fall = LYING_ANGLE + 4.0 * sin(t * 9.0) * (1.0 - t)
	goal_hand_l = Vector3(0.62, 0.75, 0.2)
	goal_hand_r = Vector3(-0.62, 0.75, 0.2)
	goal_stretch = 2.2
	goal_wide = 0.7 * (1.0 - t)
	goal_lid = 0.5 * t
	goal_mouth = Vector3(0.5, 0.2, 0.3) * (1.0 - t)
	goal_pitch = 0.0
	goal_look = 0.0
	dazed_blend = smoothstep(0.3, 1.0, t)
	if timer >= LIE_SECONDS:
		state = State.SITTING
		timer = 0.0


func _sitting() -> void:
	var t := clampf(timer / SIT_UP_SECONDS, 0.0, 1.0)
	fall = lerpf(LYING_ANGLE, SIT_ANGLE, smoothstep(0.0, 1.0, t))
	goal_hand_l = Vector3(0.55, 0.6, 0.3)
	goal_hand_r = Vector3(-0.55, 0.6, 0.3)
	goal_stretch = 2.0
	goal_lid = 0.5
	goal_wide = 0.0
	dazed_blend = 1.0
	goal_pitch = 6.0
	if timer >= SIT_UP_SECONDS:
		state = State.DAZED
		timer = 0.0
		sat_up.emit()


## Sitting up, dazed: the head wobbles in slow circles, the lids droop and a few stars go round.
func _dazed() -> void:
	fall = SIT_ANGLE
	goal_hand_l = Vector3(0.55, 0.6, 0.3)
	goal_hand_r = Vector3(-0.55, 0.6, 0.3)
	goal_stretch = 2.0
	goal_lid = 0.5
	goal_wide = 0.0
	dazed_blend = 1.0
	goal_look = 14.0 * sin(clock * 1.7 + float(index))
	goal_tilt = 11.0 * sin(clock * 1.35 + float(index) * 0.8)
	goal_pitch = 6.0 + 4.0 * sin(clock * 2.1 + float(index))
	goal_mouth = Vector3(0.35, 0.1, 0.0)


func _throw_cap(_delta: float) -> void:
	cap_flying = true
	motion.unfollow(cap)
	var up_and_back := away * (2.4 + 0.5 * float(index)) + Vector3(0.0, 3.6 + 0.4 * float(index), 0.0)
	cap_velocity = up_and_back + Vector3(0.0, 0.0, (float(index) - 1.0) * 0.8)
	cap_spin = Vector3(5.0 + float(index), 9.0, 3.0 * (float(index) - 1.0))


## The cap while it is flying: a plain ballistic arc with a spin, a bounce or two on the ground, then it lies on its side.
func _step_cap(delta: float) -> void:
	if not cap_flying:
		return
	cap_velocity.y -= GRAVITY * delta
	cap.global_position += cap_velocity * delta
	if cap_bounces < 2:
		cap.rotate_x(cap_spin.x * delta)
		cap.rotate_y(cap_spin.y * delta)
		cap.rotate_z(cap_spin.z * delta)
	if cap.global_position.y <= 0.1 and cap_velocity.y < 0.0:
		cap.global_position.y = 0.1
		cap_bounces += 1
		cap_velocity.y = -cap_velocity.y * 0.35
		cap_velocity.x *= 0.5
		cap_velocity.z *= 0.5
		cap_spin *= 0.4
		if cap_bounces >= 2:
			cap_flying = false
			cap_velocity = Vector3.ZERO
			cap.global_position.y = 0.2
			cap.rotation = Vector3(deg_to_rad(80.0), cap.rotation.y, 0.0)


func _seat_cap() -> void:
	if not motion.riders.has(cap):
		cap.top_level = false
		cap.position = Vector3(0.0, 1.17, -0.02)
		cap.rotation = Vector3(deg_to_rad(-4.0), 0.0, 0.0)
		motion.follow(&"DEF-head", cap)
	cap_flying = false
	cap_bounces = 0


func _step_stars() -> void:
	var dazed := dazed_blend
	for i in stars.size():
		var star := stars[i]
		star.visible = dazed > 0.2
		var a := sprite_clock * 3.2 + TAU * float(i) / float(stars.size())
		var head := motion.head_world.origin
		star.global_position = head + Vector3(cos(a) * 0.42, 0.52 + 0.04 * sin(a * 2.0), sin(a) * 0.42)


func _make_shield() -> void:
	shield = Node3D.new()
	shield.name = "Shield"
	paw_l.add_child(shield)
	shield.position = Vector3(0.0, 0.15, 0.0)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("#a9733b")
	wood.roughness = 0.7
	wood.rim_enabled = true
	wood.rim = 0.3
	wood.rim_tint = 0.5
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("#9aa0ad")
	iron.metallic = 0.8
	iron.roughness = 0.4
	var profile := PackedVector2Array([
		Vector2(0.0, -0.025), Vector2(0.255, -0.025), Vector2(0.275, 0.0), Vector2(0.27, 0.03), Vector2(0.24, 0.045), Vector2(0.0, 0.045),
	])
	var disc := MeshInstance3D.new()
	disc.mesh = Lathe.mesh(profile, 32, true)
	disc.material_override = wood
	shield.add_child(disc)
	var rim := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.255
	torus.outer_radius = 0.292
	torus.rings = 36
	torus.ring_segments = 10
	rim.mesh = torus
	rim.material_override = iron
	rim.position = Vector3(0.0, 0.01, 0.0)
	shield.add_child(rim)
	var boss := MeshInstance3D.new()
	var dome := SphereMesh.new()
	dome.radius = 0.08
	dome.height = 0.09
	boss.mesh = dome
	boss.material_override = iron
	boss.position = Vector3(0.0, 0.05, 0.0)
	shield.add_child(boss)
	# Three planks' worth of seams across the face.
	var seam := StandardMaterial3D.new()
	seam.albedo_color = Color("#5b381b")
	seam.roughness = 0.9
	for k in [-0.09, 0.09]:
		var line := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.006, 0.004, 0.46)
		line.mesh = box
		line.material_override = seam
		line.position = Vector3(k, 0.046, 0.0)
		shield.add_child(line)
	for part: Node in shield.get_children():
		(part as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _make_cap() -> void:
	cap = Hat.make_cap(cap_colour, plume_colour)
	add_child(cap)
	cap.scale = Vector3.ONE * CAP_SIZE
	_seat_cap()


## Three small stars that go round the head while it is dazed: soft additive dots, never a hard quad.
func _make_stars() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://glow.gdshader")
	mat.set_shader_parameter(&"brightness", 1.3)
	mat.set_shader_parameter(&"base_colour", Color(1.0, 0.85, 0.3))
	for i in 3:
		var star := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * 0.2
		star.mesh = quad
		star.material_override = mat
		star.top_level = true
		star.visible = false
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(star)
		stars.append(star)
