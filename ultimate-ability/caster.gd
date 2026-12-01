class_name Caster
extends Plush
## The wizard: a plush in a violet robe and a pointy hat, holding a staff in its right paw. The staff rides on a
## BoneAttachment3D on the hand bone, so it stays in the paw through every pose. Between casts it breathes, blinks and
## straightens its hat. It raises the staff through the gather (a pose that follows `gather(progress)`) and thrusts it
## forward on release. It never dances.
##
## The caster keeps its own light, a SpotLight3D and a small light at the staff's orb that only the caster's render layer
## sees, so it stays well lit when the moor goes dark. And it keeps full speed when the world slows: its PlushMotion divides
## Engine.time_scale out of its delta (`ignores_time_scale`), and `step()` does the same for the pose below.

## The thrust has reached its full reach: the spell goes out now.
signal thrust_peaked

enum State { IDLE, PLAIN, GATHER, THRUST, FOLLOW, LOWER }

const PLAIN_SECONDS := 0.55
const THRUST_SECONDS := 0.16
const THRUST_HOLD_SECONDS := 0.55
const FOLLOW_SECONDS := 0.5
const LOWER_SECONDS := 0.7
## How often the idle caster straightens its hat, and how long that takes.
const HAT_EVERY_SECONDS := 4.4
const HAT_SECONDS := 1.5
const POSE_RATE := 12.0
## The right paw: planted at its side, raised through the gather, thrust out on release, and the quick flick of the plain cast.
const REST_R := Vector3(-0.42, 0.6, 0.55)
const REST_L := Vector3(0.4, 0.52, 0.14)
const RAISED_R := Vector3(-0.3, 0.95, 0.62)
const RAISED_L := Vector3(0.46, 1.0, 0.36)
const THRUST_R := Vector3(-0.15, 0.52, 1.0)
const THRUST_L := Vector3(0.5, 0.74, 0.5)
const FLICK_R := Vector3(-0.32, 0.78, 0.66)
const HAT_L := Vector3(0.3, 1.25, 0.16)
## Which way the staff points in each pose (the thumb hint of the right hand, in the plush's own space). The glove holds the
## staff across the forearm, so the hint is turned square to the forearm: a hint along the forearm is not a direction at all.
const STAFF_UP := Vector3(0.0, 1.0, 0.0)
const STAFF_RAISED := Vector3(0.0, 1.0, -0.2)
const STAFF_THRUST := Vector3(0.0, 1.0, 0.9)
const STAFF_FLICK := Vector3(0.0, 1.0, 0.5)
const STAFF_LENGTH := 1.5
const STAFF_BELOW_GRIP := 0.62
const HAT_COLOUR := Color(0.3, 0.14, 0.55)
const ORB_COLOUR := Color(1.0, 0.82, 0.45)
## The orb's light when it is fully charged, and the caster's own key light, both only for the caster's render layer.
const ORB_LIGHT_ENERGY := 2.4
const KEY_LIGHT_ENERGY := 3.6

var state := State.IDLE
var clock := 0.0
var timer := 0.0
var hat_timer := 0.0
var staff: Node3D
var orb: MeshInstance3D
var orb_material := StandardMaterial3D.new()
var orb_light := OmniLight3D.new()
var key_light := SpotLight3D.new()
var hat: Node3D
var hat_tilt := 0.0
## 0 to 1: how charged the staff's orb is (it brightens, and its light grows).
var charge := 0.0
## 0 to 1: how far through the gather the pose is. Ultimate sets it from the gather clock.
var gather_progress := 0.0
var look_toward := 0.0
var goal_hand_l := REST_L
var goal_hand_r := REST_R
var goal_staff := STAFF_UP
var goal_lean := 0.0
var goal_shift := Vector3.ZERO
var goal_strain := 0.0
var goal_wide := 0.0
var goal_stretch := PlushMotion.REACH_STRETCH
var goal_pitch := 0.0
var goal_mouth := Vector3.ZERO
var goal_hat_tilt := 0.0
var goal_twist := 0.0
## The thrust has already told the moor it reached full reach.
var peaked := false


func _dress() -> void:
	tint.set_shader_parameter(&"outfit", 1)
	motion.ignores_time_scale = true
	motion.thumb_l = Vector3.UP
	motion.thumb_r = STAFF_UP
	motion.elbow_l = Vector3(0.6, -1.0, -0.4)
	motion.elbow_r = Vector3(-0.6, -1.0, -0.4)
	_make_staff()
	_make_hat()
	_make_lights()
	reset_pose()
	add_to_layer(LAYER_CASTER)


## Where the caster stands and which way its body faces (degrees).
func place_at(at: Vector3, facing: float) -> void:
	position = at
	rotation_degrees.y = facing


func reset_pose() -> void:
	state = State.IDLE
	timer = 0.0
	clock = 0.0
	hat_timer = 0.0
	charge = 0.0
	gather_progress = 0.0
	goal_hand_l = REST_L
	goal_hand_r = REST_R
	goal_staff = STAFF_UP
	goal_lean = 0.0
	goal_shift = Vector3.ZERO
	goal_strain = 0.0
	goal_wide = 0.0
	goal_stretch = PlushMotion.REACH_STRETCH
	goal_pitch = 0.0
	goal_mouth = Vector3.ZERO
	goal_hat_tilt = 0.0
	goal_twist = 0.0
	hat_tilt = 0.0
	motion.reset()
	motion.hand_l = REST_L
	motion.hand_r = REST_R
	motion.thumb_r = STAFF_UP
	motion.look_yaw = look_toward
	mouth_now = Vector3.ZERO
	update_mouth()
	_apply_hat_tilt()
	_apply_orb()


## The plain cast: a quick flick of the staff toward the trainees, nothing more.
func cast_plain() -> void:
	_enter(State.PLAIN)


## The gather: from here the pose follows `gather_progress` until `thrust()`.
func begin_gather() -> void:
	_enter(State.GATHER)


## Release: the staff thrusts at the trainees.
func thrust() -> void:
	_enter(State.THRUST)


func is_idle() -> bool:
	return state == State.IDLE


func _enter(next: State) -> void:
	state = next
	timer = 0.0


## The orb's centre in world space: where the spell leaves the staff.
func orb_world() -> Vector3:
	return orb.global_position


## Advance the caster by `d`, in real seconds: the engine's time scale has shrunk the frame's delta while the world is slowed, and
## the moor divides it back out before calling, so the caster's own clock, and every pose below, keeps full speed.
func step(d: float) -> void:
	clock += d
	timer += d
	hat_timer += d
	_goals(d)
	var k := 1.0 - exp(-POSE_RATE * d)
	motion.hand_l = motion.hand_l.lerp(goal_hand_l, k)
	motion.hand_r = motion.hand_r.lerp(goal_hand_r, k)
	motion.thumb_r = motion.thumb_r.lerp(goal_staff, k).normalized()
	motion.lean = lerpf(motion.lean, goal_lean, k)
	motion.twist = lerpf(motion.twist, goal_twist, k)
	motion.shift = motion.shift.lerp(goal_shift, k)
	motion.strain = lerpf(motion.strain, goal_strain, k)
	motion.wide = lerpf(motion.wide, goal_wide, k)
	motion.pitch = lerpf(motion.pitch, goal_pitch, k)
	motion.arm_stretch = lerpf(motion.arm_stretch, goal_stretch, k)
	motion.look_yaw = look_toward
	mouth_now = mouth_now.lerp(goal_mouth, 1.0 - exp(-16.0 * d))
	update_mouth()
	hat_tilt = lerpf(hat_tilt, goal_hat_tilt, 1.0 - exp(-9.0 * d))
	_apply_hat_tilt()
	_apply_orb()


func _goals(_d: float) -> void:
	match state:
		State.IDLE:
			_idle_goals()
		State.PLAIN:
			var t := timer / PLAIN_SECONDS
			var flick := smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.5, 1.0, t))
			goal_hand_r = REST_R.lerp(FLICK_R, flick)
			goal_staff = STAFF_UP.lerp(STAFF_FLICK, flick).normalized()
			goal_lean = 5.0 * flick
			goal_wide = 0.0
			if timer >= PLAIN_SECONDS:
				_enter(State.IDLE)
		State.GATHER:
			var p := gather_progress
			var rise := smoothstep(0.0, 0.7, p)
			goal_hand_r = REST_R.lerp(RAISED_R, rise)
			goal_hand_l = REST_L.lerp(RAISED_L, smoothstep(0.1, 0.8, p))
			goal_staff = STAFF_UP.lerp(STAFF_RAISED, rise).normalized()
			goal_lean = -7.0 * rise
			goal_shift = Vector3(0.0, 0.07 * rise, 0.0)
			goal_strain = 0.2 + 0.7 * p
			goal_wide = 0.55 * smoothstep(0.1, 0.5, p)
			goal_pitch = -5.0 * rise
			goal_stretch = lerpf(PlushMotion.REACH_STRETCH, 2.4, rise)
			goal_mouth = Vector3(0.5, 0.1, 1.0) * smoothstep(0.2, 0.6, p)
			goal_hat_tilt = -9.0 * rise
			charge = p
		State.THRUST:
			var t := clampf(timer / THRUST_SECONDS, 0.0, 1.0)
			goal_hand_r = RAISED_R.lerp(THRUST_R, smoothstep(0.0, 1.0, t))
			goal_hand_l = RAISED_L.lerp(THRUST_L, t)
			goal_staff = STAFF_RAISED.lerp(STAFF_THRUST, t).normalized()
			goal_lean = lerpf(-7.0, 20.0, t)
			goal_shift = Vector3(0.0, 0.02, 0.14 * t)
			goal_strain = 0.45
			goal_wide = 0.9
			goal_pitch = lerpf(-5.0, 4.0, t)
			goal_stretch = lerpf(2.4, 2.1, t)
			goal_mouth = Vector3(0.7, 0.28, 0.9)
			goal_hat_tilt = -16.0 * t
			if timer >= THRUST_SECONDS and not peaked:
				peaked = true
				thrust_peaked.emit()
			if timer >= THRUST_SECONDS + THRUST_HOLD_SECONDS:
				peaked = false
				_enter(State.FOLLOW)
		State.FOLLOW:
			var t := clampf(timer / FOLLOW_SECONDS, 0.0, 1.0)
			goal_hand_r = THRUST_R.lerp(REST_R + Vector3(0.0, 0.2, 0.2), t)
			goal_hand_l = THRUST_L.lerp(REST_L, t)
			goal_staff = STAFF_THRUST.lerp(STAFF_UP, t).normalized()
			goal_lean = lerpf(20.0, 3.0, t)
			goal_shift = Vector3(0.0, 0.0, 0.14 * (1.0 - t))
			goal_strain = 0.2 * (1.0 - t)
			goal_wide = 0.5 * (1.0 - t)
			goal_stretch = PlushMotion.REACH_STRETCH
			goal_mouth = Vector3(0.45, 0.12, 0.2) * (1.0 - t)
			goal_hat_tilt = lerpf(-16.0, -6.0, t)
			charge = maxf(charge - 0.04, 0.0)
			if timer >= FOLLOW_SECONDS:
				_enter(State.LOWER)
		State.LOWER:
			var t := clampf(timer / LOWER_SECONDS, 0.0, 1.0)
			goal_hand_r = (REST_R + Vector3(0.0, 0.2, 0.2)).lerp(REST_R, t)
			goal_staff = STAFF_UP
			goal_lean = lerpf(3.0, 0.0, t)
			goal_shift = Vector3.ZERO
			goal_strain = 0.0
			goal_wide = 0.0
			goal_mouth = Vector3.ZERO
			goal_hat_tilt = lerpf(-6.0, 0.0, t)
			charge = lerpf(charge, 0.0, 0.1)
			if timer >= LOWER_SECONDS:
				_enter(State.IDLE)
				hat_timer = 0.0


## Standing at rest: breathing, blinking, the staff planted, and now and then a paw up to straighten the hat.
func _idle_goals() -> void:
	goal_hand_r = REST_R
	goal_hand_l = REST_L
	goal_staff = STAFF_UP
	goal_lean = 0.0
	goal_shift = Vector3.ZERO
	goal_strain = 0.0
	goal_wide = 0.0
	goal_pitch = 0.0
	goal_stretch = PlushMotion.REACH_STRETCH
	goal_mouth = Vector3.ZERO
	goal_hat_tilt = 0.0
	goal_twist = 0.0
	charge = lerpf(charge, 0.0, 0.1)
	var since := hat_timer - HAT_EVERY_SECONDS
	if since >= 0.0 and since < HAT_SECONDS:
		var t := since / HAT_SECONDS
		# The paw goes up, nudges the brim twice, and comes down; the hat is crooked until the second nudge.
		var up := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.8, 1.0, t))
		goal_hand_l = REST_L.lerp(HAT_L + Vector3(0.0, 0.03 * sin(t * 18.0), 0.0), up)
		goal_stretch = lerpf(PlushMotion.REACH_STRETCH, 3.0, up)
		goal_hat_tilt = 14.0 * (1.0 - smoothstep(0.45, 0.75, t)) * smoothstep(0.0, 0.1, t)
		goal_pitch = -3.0 * up
	elif since >= HAT_SECONDS:
		hat_timer = 0.0
	elif hat_timer < 0.3:
		goal_hat_tilt = 0.0


func _apply_orb() -> void:
	orb_material.emission_energy_multiplier = lerpf(0.9, 5.0, charge)
	orb_light.light_energy = ORB_LIGHT_ENERGY * charge
	orb.scale = Vector3.ONE * lerpf(1.0, 1.35, charge)


func _apply_hat_tilt() -> void:
	if hat != null:
		(hat.get_child(0) as Node3D).rotation_degrees = Vector3(hat_tilt, 0.0, hat_tilt * 0.35)


## The staff: a wooden shaft with a crook at the top holding a glowing orb, built along the hand bone's X axis, so it runs
## through the paw and points wherever the right thumb hint says.
func _make_staff() -> void:
	staff = Node3D.new()
	staff.name = "Staff"
	paw_r.add_child(staff)
	# The paw's grip is a little way along the forearm from the wrist.
	staff.position = Vector3(0.0, 0.1, 0.0)
	staff.rotation_degrees = Vector3(0.0, 0.0, -90.0)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("#6b4426")
	wood.roughness = 0.65
	wood.rim_enabled = true
	wood.rim = 0.3
	wood.rim_tint = 0.5
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("#e9b44c")
	gold.metallic = 0.7
	gold.roughness = 0.3
	var profile := PackedVector2Array([
		Vector2(0.0, -STAFF_BELOW_GRIP), Vector2(0.03, -STAFF_BELOW_GRIP), Vector2(0.027, -0.4), Vector2(0.03, -0.1), Vector2(0.026, 0.3), Vector2(0.03, 0.8),
		Vector2(0.026, 1.2), Vector2(0.034, STAFF_LENGTH - STAFF_BELOW_GRIP - 0.15), Vector2(0.0, STAFF_LENGTH - STAFF_BELOW_GRIP - 0.1),
	])
	var shaft := MeshInstance3D.new()
	shaft.mesh = Lathe.mesh(profile, 14, true)
	shaft.material_override = wood
	staff.add_child(shaft)
	var top_y := STAFF_LENGTH - STAFF_BELOW_GRIP
	# The crook: a gold ring round the orb and a cap under it.
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.088
	torus.outer_radius = 0.108
	torus.rings = 28
	torus.ring_segments = 10
	ring.mesh = torus
	ring.material_override = gold
	ring.position = Vector3(0.0, top_y + 0.03, 0.0)
	ring.rotation_degrees = Vector3(70.0, 0.0, 0.0)
	staff.add_child(ring)
	var cap := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.07
	cone.bottom_radius = 0.032
	cone.height = 0.12
	cap.mesh = cone
	cap.material_override = gold
	cap.position = Vector3(0.0, top_y - 0.06, 0.0)
	staff.add_child(cap)
	orb = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.075
	sphere.height = 0.15
	sphere.radial_segments = 32
	sphere.rings = 16
	orb.mesh = sphere
	orb_material.albedo_color = ORB_COLOUR * 0.5
	orb_material.emission_enabled = true
	orb_material.emission = ORB_COLOUR
	orb_material.roughness = 0.3
	orb.material_override = orb_material
	orb.position = Vector3(0.0, top_y + 0.04, 0.0)
	staff.add_child(orb)
	# Cast shadows off: a thin shaft throws a jagged line.
	for part: Node in staff.get_children():
		(part as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	orb_light.light_color = ORB_COLOUR
	orb_light.omni_range = 3.4
	orb_light.omni_attenuation = 1.3
	orb_light.shadow_enabled = false
	orb_light.light_cull_mask = 1 << (LAYER_CASTER - 1)
	orb.add_child(orb_light)


## The hat: a wide brim, a tall cone with a bent tip and a gold band, riding on the head bone.
func _make_hat() -> void:
	hat = Hat.make_wizard_hat(HAT_COLOUR)
	add_child(hat)
	hat.position = Vector3(0.0, 1.2, -0.03)
	hat.rotation_degrees = Vector3(-8.0, 0.0, 0.0)
	motion.follow(&"DEF-head", hat)


func _make_lights() -> void:
	key_light.light_color = Color(1.0, 0.82, 0.66)
	key_light.light_energy = KEY_LIGHT_ENERGY
	key_light.spot_range = 7.0
	key_light.spot_angle = 38.0
	key_light.spot_angle_attenuation = 0.6
	key_light.shadow_enabled = false
	key_light.light_cull_mask = 1 << (LAYER_CASTER - 1)
	add_child(key_light)
	key_light.position = Vector3(1.1, 2.4, 2.2)
	key_light.look_at_from_position(key_light.position, Vector3(0.0, 0.85, 0.0), Vector3.UP)
