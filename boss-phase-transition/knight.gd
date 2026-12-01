class_name Knight
extends Plush
## The knight: a small plush with a steel sword in its right hand and a shield on its left arm. It walks toward the
## boss or away from it, swings, and raises the shield, all on the keys the fight reads. The hits it takes are
## pushed in from outside: the boss's club, its sweep and the shockwave shove it along the line between them. It
## never dances: it keeps a wary guard, flinches, and when the boss turns angry it gulps, sweats and steps back.

## The sword has reached the boss at this point in the world.
signal landed(point: Vector3)

## The plush's own scale: the clips and the arms are built for a plush about half a metre tall, so the knight is scaled up to
## a metre. Everything below that is in metres (distances, speeds) is in the world; poses are in the plush's own space.
const SIZE := 1.8
## Walking speed along the line to the boss, in metres per second, and how close and how far the knight may stand
## from the boss's middle.
const WALK_SPEED := 2.2
const MIN_DISTANCE := 2.9
const MAX_DISTANCE := 5.6
## The farthest the knight can stand and still land a cut. Past it the blade falls short, so the swing misses.
const CUT_REACH := 5.4
## Seconds of a swing: the wind-up, the cut (the hit lands at its end), the hold on the boss and the return.
const WIND_SECONDS := 0.2
const CUT_SECONDS := 0.1
const HOLD_SECONDS := 0.05
const RETURN_SECONDS := 0.3
## How far the sword's hand is drawn back, low and to the side, in the wind-up, and how far short of the aim point the wrist stops
## (the sword is long, so this is where its tip ends up).
const WIND_TARGET := Vector3(-0.72, 0.36, -0.3)
const SWORD_REACH := 0.56
## How far to the sword side of the aim line the hand stays in the cut, in the knight's own space.
const CUT_SIDE := 0.3
## The guard and the raised shield, in the knight's own space.
const GUARD_SWORD := Vector3(-0.62, 0.14, 0.2)
## Where the blade points, in the knight's own space: held up in the guard, drawn back in the wind-up. In the cut it
## points at the aim. The hilt stays in the hand; the blade's direction and length are set in the world each tick.
## In the guard the blade lies low, pointing at the boss and rising this much: below the knight's face, out to the side of it.
const GUARD_BLADE_RISE := 0.14
const WIND_BLADE := Vector3(-0.7, 0.3, -0.65)
## How long the sword is, hilt to tip, in metres.
const SWORD_LENGTH := 1.25
const GUARD_SHIELD := Vector3(0.4, 0.56, 0.3)
const BLOCK_SHIELD := Vector3(0.18, 0.7, 0.46)
const ELBOW_R := Vector3(-0.6, -1.0, -0.4)
const ELBOW_L := Vector3(0.6, -1.0, -0.4)
## The gulp: how long the swallow takes, and how deep the head dips.
const GULP_SECONDS := 0.9
const GULP_DIP := 24.0
## The swallow squashes the body: it widens and shortens by this share at the bottom of each gulp, and the knight leans
## away from the boss by LEAN_AWAY degrees from the gulp until its step back is done.
const GULP_SQUASH := 0.12
const LEAN_AWAY := 14.0
## The sweat drop's run down the face, in seconds, and how far it runs.
const SWEAT_SECONDS := 0.85
const SWEAT_RUN := 0.5
## The drop is a sprite this big, in metres, when it has grown.
const SWEAT_SIZE := 1.3
const SPRING := 90.0
const DAMPING := 12.0

## Where the boss is, so the knight faces it, and the way along the floor from the boss to the knight.
var boss: Boss
var away := Vector3.RIGHT
## How far the knight stands from the boss's middle, in metres.
var distance := 3.4
var walk_forward := false
var walk_back := false
var guarding := false
var swing_time := -1.0
var aim := Vector3.ZERO
var swings := 0
## The knockback: a straight slide from where it was hit to where it stops, slowing to a stop in `push_seconds`.
var push_from := 0.0
var push_to := 0.0
var push_time := -1.0
var push_seconds := 0.6
var step_from := 0.0
var step_goal := 0.0
var step_seconds := 0.6
var step_time := -1.0
var gulp_time := -1.0
var afraid := 0.0
var sweat_time := -1.0
var stagger := 0.0
var stagger_velocity := 0.0
var snap := 0.0
var snap_velocity := 0.0
var shield_up := 0.0
var clock := 0.0
var walking := false
var sword: Node3D
var sword_dir := Vector3(0.0, GUARD_BLADE_RISE, 1.0)
var shield: Node3D
var helmet: Node3D
var drop: Sprite3D
var heading := 0.0


func _init() -> void:
	outfit = 1
	body_colour = Color(1.0, 1.0, 1.0)
	scale = Vector3.ONE * SIZE


func _dress() -> void:
	motion.thumb_l = Vector3(-0.3, 1.0, 0.3)
	motion.thumb_r = Vector3(0.3, 1.0, 0.3)
	motion.lid = 0.05
	helmet = Gear.make_knight_helmet()
	add_child(helmet)
	motion.follow(&"DEF-head", helmet)
	sword = Gear.make_sword()
	mount_r.add_child(sword)
	shield = Gear.make_shield()
	shield.scale = Vector3(1.0, 1.0 / motion.arm_stretch, 1.0)
	shield.rotation_degrees = Vector3(0.0, 0.0, -90.0)
	shield.position = Vector3(0.02, 0.0, 0.0)
	mount_l.add_child(shield)
	drop = Sprite3D.new()
	drop.texture = _drop_picture()
	drop.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	drop.shaded = false
	drop.no_depth_test = true
	drop.pixel_size = SWEAT_SIZE / 96.0
	drop.visible = false
	drop.top_level = true
	add_child(drop)
	reset()


func reset() -> void:
	walk_forward = false
	walk_back = false
	guarding = false
	swing_time = -1.0
	swings = 0
	push_time = -1.0
	step_time = -1.0
	gulp_time = -1.0
	sweat_time = -1.0
	afraid = 0.0
	stagger = 0.0
	stagger_velocity = 0.0
	snap = 0.0
	snap_velocity = 0.0
	shield_up = 0.0
	walking = false
	drop.visible = false
	motion.reset()
	motion.lid = 0.05
	idle_speed = 1.0
	play_idle()


## Space: cut at the boss. A press while a swing is still running is ignored.
func swing() -> void:
	if swing_time >= 0.0 or boss == null or push_time >= 0.0:
		return
	swing_time = 0.0
	aim = boss.hit_point(global_position)
	swings += 1


## A shove along the line away from the boss: the knight slides to `to` metres from it and stops there exactly.
func push(to: float, seconds: float) -> void:
	push_from = distance
	push_to = clampf(to, MIN_DISTANCE, MAX_DISTANCE)
	push_seconds = seconds
	push_time = 0.0
	swing_time = -1.0
	stagger_velocity += 2.0
	snap_velocity += 150.0


## A hit that the shield took: a smaller shove and no stagger.
func block() -> void:
	shield_up = 1.0
	snap_velocity += 40.0


## A nervous step: the knight walks `to` metres from the boss, slowly, in `seconds`.
func step_to(to: float, seconds: float) -> void:
	step_from = distance
	step_goal = clampf(to, MIN_DISTANCE, MAX_DISTANCE)
	step_seconds = seconds
	step_time = 0.0


## The boss has turned angry: swallow, sweat, and take a nervous step back.
func gulp() -> void:
	gulp_time = 0.0
	sweat_time = 0.0


func step(delta: float) -> void:
	clock += delta
	if boss == null:
		return
	_move(delta)
	var line := boss.global_position - global_position
	line.y = 0.0
	heading = atan2(line.x, line.z)
	rotation.y = heading + deg_to_rad(heading_offset)
	_pose(delta)
	_aim_sword()
	_sweat(delta)


## How far the knight's body turns from facing the boss squarely toward the camera, in degrees.
var heading_offset := -36.0


func _move(delta: float) -> void:
	walking = false
	if push_time >= 0.0:
		push_time += delta
		var u := clampf(push_time / push_seconds, 0.0, 1.0)
		# A constant slowdown: the slide starts fast and reaches the stop with no speed left, at exactly `push_to`.
		distance = push_from + (push_to - push_from) * (1.0 - (1.0 - u) * (1.0 - u))
		if u >= 1.0:
			push_time = -1.0
	elif step_time >= 0.0:
		step_time += delta
		var v := clampf(step_time / step_seconds, 0.0, 1.0)
		distance = step_from + (step_goal - step_from) * ease(v, -1.4)
		walking = true
		if v >= 1.0:
			step_time = -1.0
	elif gulp_time < 0.0:
		var dir := (1.0 if walk_back else 0.0) - (1.0 if walk_forward else 0.0)
		if swing_time >= 0.0 or guarding:
			dir *= 0.4
		if dir != 0.0:
			distance = clampf(distance + dir * WALK_SPEED * delta, MIN_DISTANCE, MAX_DISTANCE)
			walking = true
	position = boss.global_position + away * distance
	position.y = 0.0
	if walking:
		play_walk(WALK_SPEED / 2.0 * (1.0 if not guarding and swing_time < 0.0 and step_time < 0.0 else 0.5))
	else:
		play_idle()


## The body's pose: a wary guard, the swing, the shield, the flinch, the gulp.
func _pose(delta: float) -> void:
	stagger_velocity += (-SPRING * stagger - DAMPING * stagger_velocity) * delta
	stagger += stagger_velocity * delta
	snap_velocity += (-SPRING * snap - DAMPING * snap_velocity) * delta
	snap += snap_velocity * delta
	shield_up = move_toward(shield_up, 1.0 if guarding else 0.0, delta * 8.0)
	var sword_hand := GUARD_SWORD + Vector3(sin(clock * 3.1) * 0.012, sin(clock * 2.3) * 0.014, 0.0)
	var cut := 0.0
	var guard_blade := _guard_blade()
	var blade := guard_blade
	if swing_time >= 0.0:
		swing_time += delta
		var contact := WIND_SECONDS + CUT_SECONDS
		var end := contact + HOLD_SECONDS + RETURN_SECONDS
		var target := to_local(aim)
		target -= (target - Vector3(-0.41, 0.65, 0.0)).normalized() * SWORD_REACH
		# The cut comes from the knight's far side, so the hand and blade stay clear of its face.
		target.x -= CUT_SIDE
		if swing_time < WIND_SECONDS:
			var u := ease(swing_time / WIND_SECONDS, -2.0)
			sword_hand = sword_hand.lerp(WIND_TARGET, u)
			blade = guard_blade.lerp(WIND_BLADE, u)
		elif swing_time < contact:
			cut = (swing_time - WIND_SECONDS) / CUT_SECONDS
			var u := ease(cut, 0.45)
			sword_hand = WIND_TARGET.lerp(target, u)
			blade = WIND_BLADE.lerp(_blade_at_aim(sword_hand), u)
		elif swing_time < contact + HOLD_SECONDS:
			sword_hand = target
			blade = _blade_at_aim(sword_hand)
			cut = 1.0
		elif swing_time < end:
			cut = 1.0 - (swing_time - contact - HOLD_SECONDS) / RETURN_SECONDS
			var u := ease(1.0 - cut, -1.6)
			sword_hand = target.lerp(sword_hand, u)
			blade = _blade_at_aim(target).lerp(guard_blade, u)
		if swing_time - delta < contact and swing_time >= contact and distance <= CUT_REACH:
			landed.emit(aim)
		if swing_time >= end:
			swing_time = -1.0
	var shield_hand := GUARD_SHIELD.lerp(BLOCK_SHIELD, shield_up)
	motion.hand_r = sword_hand
	sword_dir = blade
	motion.elbow_r = ELBOW_R
	motion.hand_l = shield_hand
	motion.elbow_l = ELBOW_L
	afraid = move_toward(afraid, 1.0 if (gulp_time >= 0.0 or step_time >= 0.0) else 0.0, delta * 5.0)
	motion.lean = 5.0 * cut - stagger * 8.0 + 4.0 * shield_up - LEAN_AWAY * afraid
	motion.twist = -12.0 * cut
	var away_local := to_local(global_position + away)
	away_local.y = 0.0
	motion.shift = away_local.normalized() * (stagger * 0.05) + boss_direction() * 0.1 * cut
	var gulp := 0.0
	if gulp_time >= 0.0:
		gulp_time += delta
		var u := gulp_time / GULP_SECONDS
		# Two quick swallows: the head dips and comes back up twice, the eyes go wide.
		gulp = maxf(sin(clampf(u * 2.0, 0.0, 1.0) * TAU) * 0.5 + 0.5, 0.0) * minf(u * 4.0, 1.0) * (1.0 - clampf((u - 0.7) / 0.3, 0.0, 1.0))
		motion.wide = minf(u * 5.0, 1.0) * (1.0 - clampf((u - 0.85) / 0.15, 0.0, 1.0))
		if gulp_time >= GULP_SECONDS:
			gulp_time = -1.0
			motion.wide = 0.0
			gulp = 0.0
	scale = Vector3(1.0 + GULP_SQUASH * 0.6 * gulp, 1.0 - GULP_SQUASH * gulp, 1.0 + GULP_SQUASH * 0.6 * gulp) * SIZE
	motion.pitch = GULP_DIP * gulp - snap * 0.1 + 2.0 * sin(clock * 1.7)
	motion.tilt = sin(clock * 1.3) * 1.5
	motion.look_yaw = sin(clock * 0.8) * 2.0


## The blade's direction in the guard: along the floor toward the boss, rising a little.
func _guard_blade() -> Vector3:
	return (boss_direction() + Vector3.UP * GUARD_BLADE_RISE).normalized()


## The blade's direction when it points at the aim from a hand at `hand`, in the knight's own space.
func _blade_at_aim(hand: Vector3) -> Vector3:
	return (to_local(aim) - hand).normalized()


## Point the sword in the world: the hilt stays in the hand bone's place, the blade goes where the pose says.
func _aim_sword() -> void:
	var up := (global_basis.orthonormalized() * sword_dir).normalized()
	var reference := Vector3.UP if absf(up.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	var side := reference.cross(up).normalized()
	var forward := up.cross(side)
	sword.global_basis = Basis(side, up, forward).scaled(Vector3.ONE * SWORD_LENGTH / Gear.SWORD_PROFILE_LENGTH)


## The way to the boss along the floor, in the knight's own space.
func boss_direction() -> Vector3:
	var toward := to_local(boss.global_position)
	toward.y = 0.0
	return toward.normalized()


## The sweat drop's run: it appears at the temple on the camera's side, grows, and runs down the face.
func _sweat(delta: float) -> void:
	if sweat_time < 0.0:
		drop.visible = false
		return
	sweat_time += delta
	var u := sweat_time / SWEAT_SECONDS
	if u >= 1.0:
		sweat_time = -1.0
		drop.visible = false
		return
	var head := motion.head_world
	drop.visible = true
	var down := ease(u, 1.7) * SWEAT_RUN
	drop.global_position = head.origin + head.basis * Vector3(0.36, 0.78, 0.3) * 1.0 - Vector3(0.0, down * SIZE, 0.0)
	var grow := minf(u * 6.0, 1.0)
	drop.scale = Vector3(1.0, 1.0 + 0.5 * u, 1.0) * grow
	drop.modulate.a = 1.0 - clampf((u - 0.8) / 0.2, 0.0, 1.0)


## A cartoon teardrop: sky blue with a darker rim and a white glint, drawn once into a texture.
func _drop_picture() -> ImageTexture:
	var size := 96
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for py in size:
		for px in size:
			var x := (px + 0.5) / size * 2.0 - 1.0
			var y := 1.0 - (py + 0.5) / size * 2.0
			# A circle low down and a point above it, blended into one outline.
			var circle := Vector2(x, y + 0.34).length() - 0.52
			var tip := maxf(absf(x) * 1.7 - (0.82 - y) * 0.62, y - 0.9)
			var d := minf(circle, maxf(tip, -(y + 0.1) + 0.0))
			var inside := clampf(0.5 - d * size * 0.5, 0.0, 1.0)
			var rim := clampf(1.0 - clampf(-d * 9.0, 0.0, 1.0), 0.0, 1.0)
			var colour := Color("#6ec6ff").lerp(Color("#2b83d6"), rim * 0.9)
			var glint := clampf(1.0 - Vector2(x + 0.2, y + 0.4).length() * 4.0, 0.0, 1.0)
			colour = colour.lerp(Color.WHITE, glint)
			image.set_pixel(px, py, Color(colour.r, colour.g, colour.b, inside))
	return ImageTexture.create_from_image(image)
