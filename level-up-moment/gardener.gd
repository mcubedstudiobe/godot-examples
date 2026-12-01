class_name Gardener
extends Plush
## The gardener: a plush in red overalls who pulls turnips out of the bed with both paws. A pull is a reach, a strain, a
## yank that pops the turnip out of the soil, and a toss into the crate. The biggest turnip is stubborn: the gardener stays
## mid-strain on it (breathing, rocking, trembling) until the level-up lets go, then yanks it free and hoists it overhead in
## a proud pose. It breathes and blinks the whole time and never dances.
##
## The turnip is free while it is being pulled. Once it pops it is carried on a BoneAttachment3D on the hand bone, so it
## stays in the paw through the carry, the toss and the hoist.

## The turnip's soil has been broken: it is moving. `stubborn` is true for the biggest one.
signal gripped(turnip: Turnip)
## The turnip has left the soil.
signal popped(turnip: Turnip)
## The turnip is overhead and the pose is held.
signal hoisted(turnip: Turnip)
## The turnip has landed in the crate.
signal landed(turnip: Turnip)

enum State { IDLE, WIPE, REACH, STRAIN, YANK, CARRY, THROW, HOIST_RISE, HOIST_HOLD, LOWER }

## Seconds for each part of a pull.
const REACH_SECONDS := 0.3
const STRAIN_SECONDS := 0.5
const YANK_SECONDS := 0.24
const CARRY_SECONDS := 0.28
const THROW_SECONDS := 0.16
const FLIGHT_SECONDS := 0.5
const WIPE_SECONDS := 1.0
const HOIST_RISE_SECONDS := 0.55
const LOWER_SECONDS := 0.45
## How high the turnip jumps out of the soil, for a small one and for the giant one, in metres.
const POP_HEIGHT := 0.26
const BIG_POP_HEIGHT := 0.34
const FLIGHT_ARC := 0.45
## The two-handed tug: the plush bends this many degrees toward the turnip to grip it, leans back this far to pull, and
## this far when it yanks it free. Its paws stay close to its body: it is the body that moves.
const REACH_LEAN := 24.0
const STRAIN_LEAN := -7.0
const YANK_LEAN := -16.0
## How far apart the two paws grip the leaves (metres, each side of the stalk), and how far the stalk leans in while pulled.
const GRIP_SPREAD := 0.13
const STALK_LEAN := 0.3
## The plush's head top, in its own space: a hoisted turnip clears it by this much.
const HEAD_TOP := 1.3
const HOIST_CLEARANCE := 0.07
## How far behind its own back the turnip swings on the way overhead, in metres.
const ARC_BEHIND := 0.55
## The arms are stubs: they stretch this much along their length to put a paw overhead.
const HOIST_STRETCH := 3.8
## How high the plush rises on its toes with the turnip overhead.
const HOIST_RISE := 0.16
## Where the turnip sits in the right hand's own frame while it is held overhead, as a share of its radius to the side.
const HOLD_SIDE := 0.96
const HOLD_UP := 0.04
const REST_L := Vector3(0.4, 0.52, 0.14)
const REST_R := Vector3(-0.4, 0.52, 0.14)
## Where the mouth sits on the head bone's side of the plush (the plush's own space), in metres.
const MOUTH_AT := Vector3(0.0, 0.64, 0.415)
## How quickly each goal is chased, per second.
const POSE_RATE := 9.0
const FACE_RATE := 14.0

var state := State.IDLE
var timer := 0.0
var clock := 0.0
var target: Turnip
var held: Turnip
var holder: BoneAttachment3D
var stubborn := false
var hoisting := false
## Where each paw was when the turnip came out, so the hoist starts from there.
var hoist_from_l := REST_L
var hoist_from_r := REST_R
var side := 1.0
var drop_point := Vector3.ZERO
var lift := 0.0
var lift_from := 0.0
var pop_height := POP_HEIGHT
var rng := RandomNumberGenerator.new()
## Where the held turnip sits when it is caught, as an offset from the paw (in the world's axes) and a rotation, and how far
## it has moved toward the overhead hold (0 to 1).
var catch_offset := Vector3.ZERO
var catch_basis := Basis.IDENTITY
var attach_blend := 1.0
var fly_from := Vector3.ZERO
var fly_spin := 0.0
var flying: Turnip
var fly_time := 0.0
var mouth_node := Node3D.new()
var mouth_hole := MeshInstance3D.new()
var mouth_teeth := MeshInstance3D.new()
var mouth_tongue := MeshInstance3D.new()

# What the pose is heading for: the body, the two hands, the face.
var goal_lean := 0.0
var goal_twist := 0.0
var goal_shift := Vector3.ZERO
var goal_pitch := 0.0
var goal_hand_l := REST_L
var goal_hand_r := REST_R
var goal_stretch := PlushMotion.REACH_STRETCH
var goal_lid := 0.1
var goal_wide := 0.0
var goal_strain := 0.0
var goal_mouth := Vector3.ZERO ## width, height, teeth
var mouth_now := Vector3.ZERO


func _dress() -> void:
	tint.set_shader_parameter(&"outfit", 1)
	_make_mouth()
	motion.thumb_l = Vector3.UP
	motion.thumb_r = Vector3.UP
	motion.elbow_l = Vector3(0.6, -1.0, -0.4)
	motion.elbow_r = Vector3(-0.6, -1.0, -0.4)
	rng.seed = 20261201
	reset_pose()


func reset_pose() -> void:
	_drop_held()
	state = State.IDLE
	timer = 0.0
	target = null
	flying = null
	lift = 0.0
	stubborn = false
	hoisting = false
	goal_lean = 0.0
	goal_twist = 0.0
	goal_shift = Vector3.ZERO
	goal_pitch = 0.0
	goal_hand_l = REST_L
	goal_hand_r = REST_R
	goal_stretch = PlushMotion.REACH_STRETCH
	goal_lid = 0.1
	goal_wide = 0.0
	goal_strain = 0.0
	goal_mouth = Vector3.ZERO
	mouth_now = Vector3.ZERO
	motion.reset()
	motion.lid = 0.1
	motion.hand_l = REST_L
	motion.hand_r = REST_R
	_update_mouth()


## The wipe at the end of a pull is not busy, but the turnip that was just thrown still is: until it lands, a new pull would
## share its drop point and its crate slot.
func is_busy() -> bool:
	return (state != State.IDLE and state != State.WIPE) or flying != null


## Start pulling this turnip. Its soil is where it stays until the yank. The drop point is where it will land in the crate.
## A stubborn turnip is held in the strain until `release()`.
func pull(turnip: Turnip, drop: Vector3, hard := false) -> void:
	target = turnip
	drop_point = drop
	stubborn = hard
	hoisting = false
	pop_height = BIG_POP_HEIGHT if hard else POP_HEIGHT
	side = 1.0 if to_local(turnip.global_position).x > 0.0 else -1.0
	lift = 0.0
	_enter(State.REACH)


## The strain is over: yank the stubborn turnip free. `hoist` raises it overhead instead of tossing it in the crate.
func release(hoist: bool) -> void:
	if state != State.STRAIN:
		return
	hoisting = hoist
	lift_from = lift
	_enter(State.YANK)
	popped.emit(target)


## The proud pose is over: bring the turnip down and put it in the crate.
func lower() -> void:
	if state == State.HOIST_HOLD or state == State.HOIST_RISE:
		_enter(State.LOWER)


func step(delta: float) -> void:
	clock += delta
	timer += delta
	match state:
		State.IDLE:
			_pose_rest()
		State.WIPE:
			_pose_wipe()
			if timer >= WIPE_SECONDS:
				_enter(State.IDLE)
		State.REACH:
			_pose_reach()
			if timer >= REACH_SECONDS:
				_enter(State.STRAIN)
				gripped.emit(target)
		State.STRAIN:
			_pose_strain()
			if not stubborn and timer >= STRAIN_SECONDS:
				release(false)
		State.YANK:
			_pose_yank()
			if timer >= YANK_SECONDS:
				_catch()
				_enter(State.HOIST_RISE if hoisting else State.CARRY)
		State.CARRY:
			_pose_carry()
			if timer >= CARRY_SECONDS:
				_enter(State.THROW)
		State.THROW:
			_pose_throw()
			if timer >= THROW_SECONDS:
				_throw()
				_enter(State.WIPE)
		State.HOIST_RISE:
			_pose_hoist(minf(timer / HOIST_RISE_SECONDS, 1.0))
			if timer >= HOIST_RISE_SECONDS:
				_enter(State.HOIST_HOLD)
				hoisted.emit(held)
		State.HOIST_HOLD:
			_pose_hoist(1.0)
		State.LOWER:
			_pose_hoist(1.0 - minf(timer / LOWER_SECONDS, 1.0))
			if timer >= LOWER_SECONDS:
				_enter(State.THROW)
	_blend_attachment(delta)
	_apply(delta)
	_fly(delta)


func _enter(next: State) -> void:
	state = next
	timer = 0.0


## The gardener is calm: gloves off, hands by its sides, a slow breath, and a blink now and then.
func _pose_rest() -> void:
	goal_lean = 0.0
	goal_twist = 0.0
	goal_shift = Vector3.ZERO
	goal_pitch = 0.0
	goal_stretch = PlushMotion.REACH_STRETCH
	goal_hand_l = REST_L + Vector3(sin(clock * 1.7) * 0.01, sin(clock * 2.3) * 0.012, 0.0)
	goal_hand_r = REST_R + Vector3(sin(clock * 1.9 + 1.0) * 0.01, sin(clock * 2.1) * 0.012, 0.0)
	goal_lid = 0.1
	goal_wide = 0.0
	goal_strain = 0.0
	goal_mouth = Vector3.ZERO


## Wipe the brow with the back of the right paw, then rest.
func _pose_wipe() -> void:
	_pose_rest()
	var along := clampf(timer / WIPE_SECONDS, 0.0, 1.0)
	var up := sin(along * PI)
	var swipe := sin(along * TAU * 2.0) * 0.06 * up
	goal_hand_r = REST_R.lerp(Vector3(-0.42 + swipe, 0.98, 0.34), up)
	goal_pitch = -4.0 * up
	goal_lid = 0.1 + 0.35 * up
	goal_lean = -3.0 * up


func _pose_reach() -> void:
	var along := ease(clampf(timer / REACH_SECONDS, 0.0, 1.0), -2.0)
	goal_lean = REACH_LEAN * along
	goal_twist = 0.0
	goal_shift = Vector3(0.0, -0.1 * along, 0.04 * along)
	goal_pitch = 4.0 * along
	goal_strain = 0.2 * along
	goal_lid = 0.1 + 0.6 * along
	goal_mouth = Vector3(0.1, 0.03, 0.0) * along
	_hands_on_leaves(along)


## The tug: both paws on the leaves, the body leaning back, eyes squeezed shut and the teeth gritted, trembling.
func _pose_strain() -> void:
	var along := clampf(timer / (STRAIN_SECONDS if not stubborn else 1.2), 0.0, 1.0)
	var hold := ease(along, -1.6)
	goal_lean = lerpf(REACH_LEAN, STRAIN_LEAN, hold)
	goal_twist = 0.0
	goal_shift = Vector3(0.0, -0.1 + 0.03 * hold, 0.04 - 0.1 * hold)
	goal_pitch = lerpf(4.0, -3.0, hold)
	goal_strain = 1.0
	goal_lid = 1.0
	goal_mouth = Vector3(0.15, 0.034, 1.0)
	# The turnip gives a little: it rises a hair and rocks in the soil with the gardener's own wobble.
	lift = (0.025 if not stubborn else 0.04) * hold + sin(clock * TAU * 2.4) * 0.006
	_rock(target, 1.0 + 0.5 * hold)
	_hands_on_leaves(1.0)


func _pose_yank() -> void:
	var along := clampf(timer / YANK_SECONDS, 0.0, 1.0)
	var out := 1.0 - pow(1.0 - along, 3.0)
	lift = lerpf(lift_from, pop_height, out)
	goal_lean = lerpf(STRAIN_LEAN, YANK_LEAN, out)
	goal_twist = 0.0
	goal_shift = Vector3(0.0, 0.04 * out, -0.14 * out)
	goal_pitch = lerpf(-3.0, -8.0, out)
	goal_strain = 1.0 - 0.5 * out
	goal_lid = lerpf(1.0, 0.1, out)
	goal_wide = 0.4 * out
	goal_mouth = Vector3(0.1, 0.08, 0.0).lerp(Vector3(0.15, 0.034, 1.0), 1.0 - out)
	_rock(target, 1.0 - out)
	_hands_on_leaves(1.0)


## The turnip is out. Catch it in the paw that has hold of its leaves: it becomes a child of the hand bone.
func _catch() -> void:
	held = target
	hoist_from_l = motion.hand_l
	hoist_from_r = motion.hand_r
	holder = paw_l if side > 0.0 else paw_r
	catch_offset = held.global_position - holder.global_position
	catch_basis = held.global_basis.orthonormalized()
	held.reparent(holder, true)
	attach_blend = 0.0
	held.set_shake(0.0)


func _pose_carry() -> void:
	var along := ease(clampf(timer / CARRY_SECONDS, 0.0, 1.0), -1.5)
	var holding_l := side > 0.0
	goal_lean = lerpf(YANK_LEAN, 0.0, along)
	goal_twist = lerpf(side * 12.0, -side * 14.0, along)
	goal_shift = Vector3.ZERO
	goal_pitch = lerpf(-10.0, 4.0, along)
	goal_strain = 0.2
	goal_wide = 0.2
	goal_lid = 0.1
	goal_mouth = Vector3(0.1, 0.06, 0.0)
	# The holding paw lifts the turnip across the body toward the crate; the other rests.
	var wind := Vector3(-side * 0.1, 0.62, 0.36)
	if holding_l:
		goal_hand_l = wind
		goal_hand_r = REST_R
	else:
		goal_hand_r = wind
		goal_hand_l = REST_L


func _pose_throw() -> void:
	var along := clampf(timer / THROW_SECONDS, 0.0, 1.0)
	var holding_l := side > 0.0
	goal_twist = lerpf(-side * 14.0, side * 10.0, ease(along, 0.6))
	goal_lean = 4.0
	goal_pitch = 0.0
	var out := Vector3(0.5 * -side * -1.0 * 0.0, 0.7, 0.5)
	out.x = 0.26 * -side
	if holding_l:
		goal_hand_l = out
	else:
		goal_hand_r = out
	goal_mouth = Vector3(0.1, 0.07, 0.0)


## Let go: the turnip leaves the paw and flies to the crate along a short arc.
func _throw() -> void:
	flying = held
	held = null
	holder = null
	flying.reparent(get_parent(), true)
	fly_from = flying.global_position
	fly_spin = rng.randf_range(-3.0, 3.0)
	fly_time = 0.0
	flying.set_shake(0.0)


func _fly(delta: float) -> void:
	if flying == null:
		return
	fly_time += delta
	var along := clampf(fly_time / FLIGHT_SECONDS, 0.0, 1.0)
	var arc := Vector3.UP * FLIGHT_ARC * 4.0 * along * (1.0 - along)
	flying.global_position = fly_from.lerp(drop_point, along) + arc
	flying.rotation.z += fly_spin * delta * (1.0 - along)
	if along >= 1.0:
		var done := flying
		flying = null
		done.global_position = drop_point
		done.rotation = Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-3.0, 3.0), rng.randf_range(-0.5, 0.5))
		landed.emit(done)


## Both paws take the turnip overhead (`along` 0 is where it was caught, 1 is overhead), and the gardener rises on its toes
## and stands proud.
func _pose_hoist(along: float) -> void:
	var out := ease(along, -2.0)
	var radius := held.radius if held != null else 0.28
	var bob := sin(clock * 2.1) * 0.012 * out
	var middle := Vector3(0.0, HEAD_TOP + radius + HOIST_CLEARANCE + bob, 0.0)
	# The turnip swings up behind the gardener's head, so it never passes in front of the face on the way.
	var behind := Vector3(0.0, 0.0, -ARC_BEHIND * sin(out * PI))
	goal_hand_r = hoist_from_r.lerp(middle + Vector3(-(radius * 0.97 + 0.02), -0.02, 0.0), out) + behind
	goal_hand_l = hoist_from_l.lerp(middle + Vector3(radius * 0.97 + 0.02, -0.02, 0.0), out) + behind
	goal_stretch = lerpf(PlushMotion.REACH_STRETCH, HOIST_STRETCH, out)
	goal_lean = lerpf(YANK_LEAN, -4.0, out)
	goal_twist = 0.0
	goal_shift = Vector3(0.0, HOIST_RISE * out, -0.05 * out)
	goal_pitch = -6.0 * out
	goal_lid = lerpf(0.1, 0.0, out)
	goal_wide = 0.35 * out
	goal_strain = 0.35 * (1.0 - out) + 0.1
	goal_mouth = Vector3(0.1, 0.085, 0.0) * out
	motion.thumb_r = Vector3(1.0, 0.0, 0.0)
	motion.thumb_l = Vector3(-1.0, 0.0, 0.0)
	attach_blend = out


## Both paws take hold of the leaves, one each side of the stalk. `along` brings them in from where they rest.
func _hands_on_leaves(along: float) -> void:
	if target == null:
		return
	var grip := to_local(target.grip_point())
	var spread := Vector3(GRIP_SPREAD, 0.0, 0.0)
	goal_hand_l = REST_L.lerp(grip + spread, along)
	goal_hand_r = REST_R.lerp(grip - spread, along)
	# The paws take hold of the leaves, so the targets are the grip itself rather than a smoothed goal.
	motion.hand_l = goal_hand_l
	motion.hand_r = goal_hand_r


## The turnip rocks in its soil as the gardener strains: a tilt that follows the gardener's own wobble.
func _rock(turnip: Turnip, amount: float) -> void:
	if turnip == null:
		return
	turnip.position = turnip.home + Vector3(0.0, lift, 0.0)
	# The stalk leans in toward the gardener (the gardener is behind the turnip, so toward -z) and rocks with the wobble.
	turnip.rotation = Vector3(-STALK_LEAN * minf(amount, 1.0) + sin(clock * TAU * 2.4 + 1.0) * 0.05 * amount, turnip.rotation.y, sin(clock * TAU * 2.4) * 0.07 * amount)
	turnip.set_shake(1.0 if state == State.STRAIN else 0.4)


## While the turnip is in the paw (it is a child of the paw's bone attachment), place it from the paw: where it was caught,
## then, for the hoist, upright between the two paws. The paw's bone is stretched when the gardener reaches, so the turnip
## is given its place in the world each tick (from the paw's position) rather than a local offset that would stretch it too.
func _blend_attachment(_delta: float) -> void:
	if held == null or holder == null:
		return
	var offset := catch_offset
	var basis := catch_basis
	if state == State.HOIST_RISE or state == State.HOIST_HOLD or state == State.LOWER:
		# Held overhead it stands upright: its offset from this paw is fixed in the gardener's own axes (the paw is on the
		# turnip's side), so it moves wherever the paw moves.
		var sign := -1.0 if holder == paw_l else 1.0
		var overhead := global_basis * Vector3(sign * held.radius * HOLD_SIDE, HOLD_UP - Turnip.MIDDLE_HEIGHT * held.radius, 0.0)
		offset = catch_offset.lerp(overhead, attach_blend)
		basis = Basis(catch_basis.get_rotation_quaternion().slerp(global_basis.get_rotation_quaternion(), attach_blend))
	held.global_transform = Transform3D(basis, holder.global_position + offset)


func _apply(delta: float) -> void:
	var k := 1.0 - exp(-delta * POSE_RATE)
	var f := 1.0 - exp(-delta * FACE_RATE)
	motion.lean = lerpf(motion.lean, goal_lean, k)
	motion.twist = lerpf(motion.twist, goal_twist, k)
	motion.look_yaw = motion.twist * 0.95
	motion.shift = motion.shift.lerp(goal_shift, k)
	motion.pitch = lerpf(motion.pitch, goal_pitch, k)
	motion.arm_stretch = lerpf(motion.arm_stretch, goal_stretch, k)
	motion.strain = lerpf(motion.strain, goal_strain, k)
	motion.lid = lerpf(motion.lid, goal_lid, f)
	motion.wide = lerpf(motion.wide, goal_wide, f)
	motion.breath_depth = 1.0 + 0.8 * motion.strain
	# While gripping, both paws are already on the leaves; at every other time they chase their goals.
	if state != State.REACH and state != State.STRAIN and state != State.YANK:
		motion.hand_l = motion.hand_l.lerp(goal_hand_l, k)
		motion.hand_r = motion.hand_r.lerp(goal_hand_r, k)
	mouth_now = mouth_now.lerp(goal_mouth, f)
	_update_mouth()


## Drop whatever is in the paw (used when the garden starts again).
func _drop_held() -> void:
	if held != null and is_instance_valid(held):
		held.reparent(get_parent(), true)
	held = null
	holder = null


func _make_mouth() -> void:
	add_child(mouth_node)
	mouth_node.position = MOUTH_AT
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("#2a0d1c")
	dark.roughness = 0.9
	var white := StandardMaterial3D.new()
	white.albedo_color = Color("#fff8ea")
	white.roughness = 0.6
	var pink := StandardMaterial3D.new()
	pink.albedo_color = Color("#ff6f8f")
	pink.roughness = 0.8
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 40
	sphere.rings = 20
	mouth_hole.mesh = sphere
	mouth_hole.material_override = dark
	mouth_node.add_child(mouth_hole)
	mouth_teeth.mesh = sphere
	mouth_teeth.material_override = white
	mouth_node.add_child(mouth_teeth)
	mouth_tongue.mesh = sphere
	mouth_tongue.material_override = pink
	mouth_node.add_child(mouth_tongue)
	motion.follow(&"DEF-head", mouth_node)
	mouth_node.visible = false


## The Godot plush's mouth is a line on its fabric, so a gritted or open mouth is a small dark oval laid on top of it.
func _update_mouth() -> void:
	var open := mouth_now.y
	mouth_node.visible = mouth_now.x > 0.01 and open > 0.012
	mouth_hole.scale = Vector3(mouth_now.x, open, 0.02)
	mouth_teeth.scale = Vector3(mouth_now.x * 0.86, open * 0.46 * mouth_now.z, 0.022)
	mouth_teeth.position = Vector3(0.0, open * 0.34, 0.004)
	var tongue := 1.0 - mouth_now.z
	mouth_tongue.scale = Vector3(mouth_now.x * 0.6, open * 0.45, 0.022) * tongue
	mouth_tongue.position = Vector3(0.0, -open * 0.4, 0.004)
