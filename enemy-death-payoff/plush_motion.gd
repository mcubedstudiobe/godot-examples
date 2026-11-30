class_name PlushMotion
extends SkeletonModifier3D
## Keeps a plush alive on top of its held pose: a hero who guards with a big mallet and swings it,
## an enemy who is wary of the hero, and blinking for both. A SkeletonModifier3D only adds to the
## pose for this frame, so the held pose underneath never drifts. The factory switches it off for
## a plush it has swapped for pieces.
##
## The swing is procedural. factory.gd says how many seconds of it have passed; this node turns
## that into arm bones every frame, so the swing slows with Engine.time_scale (hit-stop) and holds
## when the game pauses, while the breathing and the blinking carry on.
##
## The enemy is wary, never dancing. It watches the hero, shifts its weight and glances away now
## and then; backs away and throws its arms up while the mallet winds up; and once it is hit it
## trembles and squeezes its eyes shut as it swells. Every reaction is a pure function of what
## factory.gd tells it and of its own clock, with no randomness.

enum Mode { HERO, WARY }

## The swing is a list of keys: [seconds, alpha, beta, lunge, lift, twist, ease]. The mallet's
## handle points alpha degrees from straight up towards the front (90 is level) and beta degrees
## from straight ahead towards the hero's left. lunge slides the body forward and lift raises it,
## both in metres. twist turns the hips about the vertical, in degrees. ease shapes the way in from
## the previous key: above 1 starts slowly and ends fast. The third key is the contact: the mallet
## is on the enemy and factory.gd resolves the hit.
const SWING := [
	[0.0, 8.0, -6.0, 0.0, 0.0, 0.0, 1.0],
	[0.38, -72.0, 0.0, -0.1, 0.15, -16.0, 0.45],
	[0.52, 68.0, 14.0, 0.3, 0.0, 14.0, 3.5],
	[0.74, 104.0, 16.0, 0.38, 0.0, 22.0, 0.4],
	[1.34, 8.0, -6.0, 0.0, 0.0, 0.0, -2.0],
]
## Radians per second of game time for the swell's tremble.
const TREMBLE_RATE := 114.0
const HANDLE_GUARD := Vector2(8.0, -6.0)

@export var mode := Mode.HERO
@export var tempo := 112.0 ## beats per minute

## The plush's shader material, for blinking.
var material: ShaderMaterial
var time := 0.0
var next_blink := 1.7
var blink := 0.0
## Seconds of the swing the hero has run (negative for none).
var swing_time := -1.0

## The wary enemy, set by factory.gd.
## Degrees the hero stands to the enemy's side of the way it faces.
var watch_yaw := 0.0
## 0 to 1: how far into the hero's wind-up the swing is (0 when no swing is coming).
var threat := 0.0
## 0 to 1: how far the enemy has swollen; it trembles and screws its eyes shut.
var swelling := 0.0
var threat_now := 0.0
var squint := 0.0


## Seconds into the swing at which the mallet meets the enemy.
static func contact_time() -> float:
	return SWING[2][0]


## Seconds the swing takes from the first move to the guard again.
static func duration() -> float:
	return SWING[-1][0]


## Which way the handle points, in the hero's own space, for these angles in radians.
static func handle_direction(alpha: float, beta: float) -> Vector3:
	return Vector3(0.0, cos(alpha), sin(alpha)).rotated(Vector3.UP, beta)


## Which way the mallet head is travelling at the moment of contact, in the hero's own space.
static func swing_direction() -> Vector3:
	var at: float = SWING[2][0]
	var before := _sample(SWING, at - 0.03)
	var after := _sample(SWING, at + 0.03)
	var from := handle_direction(deg_to_rad(before[0]), deg_to_rad(before[1]))
	var to := handle_direction(deg_to_rad(after[0]), deg_to_rad(after[1]))
	return (to - from).normalized()


func _process_modification_with_delta(delta: float) -> void:
	time += delta
	var skeleton := get_skeleton()
	var beat := time * tempo / 60.0 * TAU
	if mode == Mode.WARY:
		_wary(skeleton, delta)
	else:
		_hero(skeleton, beat)
	_blink(delta)


func _hero(skeleton: Skeleton3D, beat: float) -> void:
	var breath := sin(beat * 0.25)
	var alpha := HANDLE_GUARD.x + breath * 1.5
	var beta := HANDLE_GUARD.y
	var lunge := 0.0
	var lift := 0.0
	var twist := 0.0
	if swing_time >= 0.0:
		var key := _sample(SWING, swing_time)
		alpha = key[0]
		beta = key[1]
		lunge = key[2]
		lift = key[3]
		twist = key[4]
	# The body: a slow breath at rest, and the hips driving the swing.
	_lift(skeleton, Vector3(0.0, (breath * 0.5 + 0.5) * 0.016 + lift, lunge))
	_turn(skeleton, &"DEF-hips", Vector3(0.0, twist, 0.0))
	_turn(skeleton, &"DEF-head", Vector3(breath * 3.5 + lunge * 20.0, 0.0, 0.0))
	_mallet_arm(skeleton, deg_to_rad(alpha), deg_to_rad(beta))
	_off_arm(skeleton, breath)


## The mallet arm. The handle direction comes first; the forearm is turned square to it so the
## handle crosses the paw, and the upper arm bends to meet the forearm.
func _mallet_arm(skeleton: Skeleton3D, alpha: float, beta: float) -> void:
	var handle := handle_direction(alpha, beta)
	var right := Vector3.LEFT
	var forearm := (handle.cross(right) + Vector3(0.0, 0.0, 0.25))
	forearm = (forearm - handle * forearm.dot(handle)).normalized()
	var upper := (Vector3(-0.75, -0.7, 0.0) + forearm * 0.7).normalized()
	_aim(skeleton, &"DEF-upper_arm.R", upper)
	_aim(skeleton, &"DEF-forearm.R", forearm)
	_frame(skeleton, &"DEF-hand.R", forearm, handle)


## The other arm: a fist bent up in front of the chest, breathing with the hero.
func _off_arm(skeleton: Skeleton3D, breath: float) -> void:
	var upper := Vector3(0.55, -0.55, 0.45).normalized()
	var forearm := Vector3(-0.25, 0.45 + breath * 0.03, 0.85).normalized()
	_aim(skeleton, &"DEF-upper_arm.L", upper)
	_aim(skeleton, &"DEF-forearm.L", forearm)
	_frame(skeleton, &"DEF-hand.L", forearm, Vector3.RIGHT)


## Forget every reaction (a reset): the wary stance, nothing in progress.
func calm() -> void:
	threat = 0.0
	threat_now = 0.0
	swelling = 0.0
	swing_time = -1.0
	squint = 0.0


func _wary(skeleton: Skeleton3D, delta: float) -> void:
	threat_now = move_toward(threat_now, threat, delta * 8.0)
	var breath := sin(time * 3.0)
	var sway := sin(time * 0.9)
	# Wary: weight shifts from foot to foot, and every few seconds a nervous glance away.
	var glance := maxf(_pulse(5.3, 2.9, 0.8), _pulse(8.9, 6.1, 0.7))
	var calm_ness := 1.0 - threat_now
	var look := watch_yaw * (0.85 + 0.15 * threat_now) - glance * (watch_yaw * 0.9 + 10.0) * calm_ness
	look += sin(time * 11.0) * (0.8 + 4.0 * threat_now)
	# Swelling: a fast tremble on game time, so it slows with Engine.time_scale like everything else.
	var shiver := sin(time * TREMBLE_RATE) * swelling
	_lift(skeleton, Vector3(sway * 0.008 + shiver * 0.012, (breath * 0.5 + 0.5) * 0.012, 0.0))
	_turn(skeleton, &"DEF-hips", Vector3(-threat_now * 18.0, watch_yaw * 0.3, sway * 2.5 + shiver * 3.0))
	_turn(skeleton, &"DEF-head", Vector3(breath * 2.5 - threat_now * 10.0, look - watch_yaw * 0.3, shiver * 5.0))
	# Arms: up and bent across the face against the swing; out and rigid as it swells.
	var arms := threat_now * 70.0 + swelling * 30.0
	var elbows := threat_now * 95.0 + swelling * 15.0
	_turn(skeleton, &"DEF-upper_arm.L", Vector3(0.0, 0.0, arms))
	_turn(skeleton, &"DEF-upper_arm.R", Vector3(0.0, 0.0, -arms))
	_turn(skeleton, &"DEF-forearm.L", Vector3(0.0, 0.0, elbows))
	_turn(skeleton, &"DEF-forearm.R", Vector3(0.0, 0.0, -elbows))
	squint = maxf(threat_now * 0.85, swelling)


## A smooth 0 to 1 pulse: `length` seconds long, starting `start` seconds into every `period`.
func _pulse(period: float, start: float, length: float) -> float:
	var at := fmod(time, period) - start
	if at < 0.0 or at > length:
		return 0.0
	return pow(sin(PI * at / length), 2.0)


func _blink(delta: float) -> void:
	next_blink -= delta
	if next_blink <= 0.0:
		blink = 1.0
		next_blink = 2.2 + fmod(time * 7.31, 1.6)
	blink = move_toward(blink, 0.0, delta * 7.0)
	if material != null:
		material.set_shader_parameter(&"blink", maxf(blink, squint))


## The values between two keys of a swing at this time, eased.
static func _sample(keys: Array, at: float) -> Array:
	var last: Array = keys[-1]
	if at >= last[0]:
		return last.slice(1, 6)
	for i in range(1, keys.size()):
		var to: Array = keys[i]
		if at <= to[0]:
			var from: Array = keys[i - 1]
			var along := ease(inverse_lerp(from[0], to[0], at), to[6])
			var out := []
			for k in range(1, 6):
				out.append(lerpf(from[k], to[k], along))
			return out
	return last.slice(1, 6)


func _turn(skeleton: Skeleton3D, bone: StringName, degrees: Vector3) -> void:
	var i := skeleton.find_bone(bone)
	var turn := Quaternion.from_euler(degrees * PI / 180.0)
	skeleton.set_bone_pose_rotation(i, skeleton.get_bone_pose_rotation(i) * turn)


func _lift(skeleton: Skeleton3D, offset: Vector3) -> void:
	skeleton.set_bone_pose_position(0, skeleton.get_bone_pose_position(0) + offset)


## Point a bone's own Y axis (the way the limb runs) along a direction in skeleton space.
func _aim(skeleton: Skeleton3D, bone: StringName, direction: Vector3) -> void:
	var i := skeleton.find_bone(bone)
	var pose := skeleton.get_bone_global_pose(i)
	pose.basis = Basis(Quaternion(pose.basis.y.normalized(), direction)) * pose.basis
	skeleton.set_bone_global_pose(i, pose)


## Set a bone's whole frame: Y along the limb, X as close to the hint as that allows.
func _frame(skeleton: Skeleton3D, bone: StringName, along: Vector3, across: Vector3) -> void:
	var i := skeleton.find_bone(bone)
	var pose := skeleton.get_bone_global_pose(i)
	var x := (across - along * across.dot(along)).normalized()
	pose.basis = Basis(x, along, x.cross(along))
	skeleton.set_bone_global_pose(i, pose)
