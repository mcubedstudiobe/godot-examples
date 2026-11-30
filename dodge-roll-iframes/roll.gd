class_name Roller
extends Node3D
## The plush jogging in the temple court, and the roll that gets it past the darts.
##
## Press roll (Space) and it rolls forward. Each stage adds one more thing to the roll, on top of the
## one before:
##   stage 0  a plain roll: it moves the plush, at one steady speed, and the hurtbox stays on
##   stage 1  i-frames: the hurtbox `Area3D` is switched off from the first frame of the roll
##   stage 2  showing it: the plush turns translucent while it is protected and leaves copies behind
##   stage 3  speed: the roll's speed is sampled from a `Curve`, fast at the start and soft at the end
##   stage 4  dust and sound: dust where it pushes off, and a swish that follows the speed
## Every number is a named constant, and the randomness is seeded, so a run is the same every time.

const PLUSH_SCENE := preload("res://plush.tscn")
const GHOST_SHADER := preload("res://ghost.gdshader")
const DEPTH_SHADER := preload("res://ghost_depth.gdshader")
const OUTLINE_SHADER := preload("res://hurtbox.gdshader")
const SWISH := preload("res://sounds/swish.wav")

## The plush's jog, in metres per second, and how its clip is paced against it.
const RUN_SPEED := 2.4
## After a roll the plush stays where it ended for RETURN_DELAY seconds, then backs to its home place at RETURN_SPEED.
const RETURN_DELAY := 1.8
const RETURN_SPEED := 1.3
## The roll: how long it lasts and how far it carries the plush, in seconds and metres.
const ROLL_SECONDS := 0.56
const ROLL_DISTANCE := 1.4
## Frame-one protection: the hurtbox is off from the first frame of the roll until this many seconds in.
const PROTECTED_SECONDS := 0.42
## How soon after one roll the next one can start.
const ROLL_COOLDOWN := 0.2
## The somersault: how high the plush hops in its arc, in metres, and how far it turns, in degrees.
const ROLL_HOP := 0.3
const ROLL_TURN_DEGREES := 360.0
## Where the plush's middle is, in metres above its feet: the roll turns about this point.
const BODY_CENTRE := 0.62
## Translucency while protected (1 is solid), and how fast it fades in and out, per second.
const PROTECTED_ALPHA := 0.55
const ALPHA_RATE := 14.0
## Afterimages: one copy every this many seconds of the roll, and how long each one takes to fade.
## A copy is left every AFTERIMAGE_SPACING metres along the roll, wider than the body so copies never overlap it.
## Only the newest three are kept, from the nearest to the farthest, and each fades out when it is old.
const AFTERIMAGE_SPACING := 0.5
const AFTERIMAGE_ALPHAS := [0.25, 0.15, 0.08]
const AFTERIMAGE_LIFE := 0.45
const AFTERIMAGE_TINT := Color(0.55, 0.8, 1.0)
## The swish's pitch at the start of the roll (full speed) and at the end (stopped).
const SWISH_PITCH_FAST := 1.2
const SWISH_PITCH_SLOW := 0.5
const SWISH_DB := -4.0
## Dust at the push-off: how many puffs.
const DUST_PUFFS := 12
## The hurtbox: a capsule around the plush. Darts hit it only while it is monitorable.
const HURT_RADIUS := 0.5
const HURT_HEIGHT := 1.3
const HURT_CENTRE := 0.65
## Physics layers: hurtboxes are on layer 2, and darts look for layer 2.
const HURT_LAYER := 2

## The speed curve, in time (0 to 1, across the roll) and speed (1 is the fastest). It starts at full
## speed and eases to a stop.
var speed_curve := _make_curve()

var stage := 0
var plush: Plush
var pivot := Node3D.new()
var hurtbox := Area3D.new()
var outline := MeshInstance3D.new()
var outline_material := ShaderMaterial.new()
var puffs: Puffs
var swish_player := AudioStreamPlayer.new()
var solid_material: ShaderMaterial
var ghost_depth := ShaderMaterial.new()
var ghost_colour := ShaderMaterial.new()
var afterimages: Array[Dictionary] = []

var clock := 0.0
var rolling := false
var roll_time := 0.0
var cooldown := 0.0
var distance_rolled := 0.0
var last_speed := 0.0
var alpha := 1.0
var outline_power := 1.0
var next_afterimage_at := 0.0
var peak_speed := 0.0
var rolls_started := 0
var home_x := 0.0
var idle_clock := 0.0
var pending_roll := false
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	_add_actions()
	plush = PLUSH_SCENE.instantiate()
	pivot.name = "Pivot"
	pivot.position.y = BODY_CENTRE
	add_child(pivot)
	plush.position.y = -BODY_CENTRE
	pivot.add_child(plush)
	solid_material = plush.tint
	var shape := CapsuleShape3D.new()
	shape.radius = HURT_RADIUS
	shape.height = HURT_HEIGHT
	var collision := CollisionShape3D.new()
	collision.shape = shape
	hurtbox.name = "Hurtbox"
	hurtbox.add_child(collision)
	hurtbox.position.y = HURT_CENTRE
	hurtbox.collision_layer = HURT_LAYER
	hurtbox.collision_mask = 0
	hurtbox.monitoring = false
	add_child(hurtbox)
	var capsule := CapsuleMesh.new()
	capsule.radius = HURT_RADIUS
	capsule.height = HURT_HEIGHT
	capsule.radial_segments = 40
	capsule.rings = 16
	outline_material.shader = OUTLINE_SHADER
	outline.mesh = capsule
	outline.material_override = outline_material
	outline.position.y = HURT_CENTRE
	outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(outline)
	ghost_depth.shader = DEPTH_SHADER
	ghost_colour.shader = GHOST_SHADER
	ghost_colour.set_shader_parameter(&"albedo_texture", Plush.ALBEDO)
	ghost_depth.next_pass = ghost_colour
	swish_player.stream = SWISH
	swish_player.volume_db = SWISH_DB
	add_child(swish_player)
	plush.motion.extra_materials.append(ghost_colour)
	peak_speed = _peak_speed()


## Put the plush at `x`, running, with nothing stuck to it. `new_stage` is how many steps are on.
func start(new_stage: int, x: float) -> void:
	stage = new_stage
	home_x = x
	idle_clock = 0.0
	position = Vector3(x, 0.0, 0.0)
	rotation.y = PI / 2.0
	rng.seed = 20261130
	clock = 0.0
	rolling = false
	roll_time = 0.0
	cooldown = 0.0
	alpha = 1.0
	pending_roll = false
	last_speed = 0.0
	hurtbox.monitorable = true
	for a in afterimages:
		(a["node"] as Node).queue_free()
	afterimages.clear()
	_apply_alpha()
	pivot.rotation = Vector3.ZERO
	pivot.position.y = BODY_CENTRE
	plush.run_at(RUN_SPEED * 0.5)
	plush.motion.reset()


func step(delta: float) -> void:
	clock += delta
	cooldown = maxf(cooldown - delta, 0.0)
	if pending_roll and not rolling and cooldown <= 0.0:
		_begin_roll()
	pending_roll = false
	if rolling:
		_step_roll(delta)
	else:
		# The plush jogs on the spot. After a roll it backs to its home place, so every roll starts from the same mark.
		idle_clock += delta
		last_speed = 0.0
		if idle_clock > RETURN_DELAY and position.x > home_x:
			var back := minf(RETURN_SPEED * delta, position.x - home_x)
			position.x -= back
			last_speed = -back / delta
		plush.run_at(RUN_SPEED * 0.5)
	_fade(delta)
	_age_afterimages(delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"roll"):
		pending_roll = true


## The forehead: where a dart is aimed, in world space.
func head_position() -> Vector3:
	return global_position + Vector3(0.0, 0.95, 0.0)


func is_vulnerable() -> bool:
	return hurtbox.monitorable


func _begin_roll() -> void:
	rolling = true
	roll_time = 0.0
	distance_rolled = 0.0
	next_afterimage_at = AFTERIMAGE_SPACING
	rolls_started += 1
	idle_clock = 0.0
	if stage >= 1:
		# The i-frames start on the very first frame of the roll, so a press that comes late still saves you.
		hurtbox.monitorable = false
	if stage >= 4:
		puffs.burst(global_position + Vector3(-0.2, 0.05, 0.0), DUST_PUFFS, rng)
		swish_player.pitch_scale = SWISH_PITCH_FAST
		swish_player.play()
	if stage >= 2:
		_spawn_afterimage()
	plush.motion.rolling = true


func _step_roll(delta: float) -> void:
	roll_time += delta
	var t := clampf(roll_time / ROLL_SECONDS, 0.0, 1.0)
	var speed := ROLL_DISTANCE / ROLL_SECONDS
	if stage >= 3:
		# The speed is read off the curve: full at the start, easing out to a stop.
		speed = peak_speed * speed_curve.sample(t)
	if t >= 1.0:
		speed = 0.0
	position.x += speed * delta
	distance_rolled += speed * delta
	last_speed = speed
	var turn := smoothstep(0.0, 1.0, t)
	pivot.rotation.x = deg_to_rad(ROLL_TURN_DEGREES) * turn
	pivot.position.y = BODY_CENTRE + ROLL_HOP * sin(PI * t)
	plush.run_at(RUN_SPEED * 0.6)
	if stage >= 4 and swish_player.playing:
		swish_player.pitch_scale = lerpf(SWISH_PITCH_SLOW, SWISH_PITCH_FAST, speed / peak_speed)
	if stage >= 2:
		while distance_rolled >= next_afterimage_at and t < 1.0:
			next_afterimage_at += AFTERIMAGE_SPACING
			_spawn_afterimage()
	if roll_time >= PROTECTED_SECONDS and not hurtbox.monitorable and stage >= 1:
		hurtbox.monitorable = true
	if t >= 1.0:
		rolling = false
		idle_clock = 0.0
		cooldown = ROLL_COOLDOWN
		pivot.rotation = Vector3.ZERO
		pivot.position.y = BODY_CENTRE
		plush.motion.rolling = false
		hurtbox.monitorable = true


## Translucent while protected, solid otherwise, and the outline shows whether the hurtbox is live.
func _fade(delta: float) -> void:
	var protected := stage >= 1 and not hurtbox.monitorable
	var want := PROTECTED_ALPHA if (stage >= 2 and protected) else 1.0
	alpha = move_toward(alpha, want, ALPHA_RATE * delta)
	_apply_alpha()
	outline_power = move_toward(outline_power, 1.0 if hurtbox.monitorable else 0.0, delta * 30.0)
	outline_material.set_shader_parameter(&"power", outline_power)
	outline.visible = outline_power > 0.002


func _apply_alpha() -> void:
	if alpha >= 0.999:
		plush.mesh.material_override = solid_material
	else:
		ghost_colour.set_shader_parameter(&"alpha", alpha)
		plush.mesh.material_override = ghost_depth


## A copy of the plush as it is right now, which fades out where it was left.
func _spawn_afterimage() -> void:
	var baked := plush.mesh.bake_mesh_from_current_skeleton_pose()
	var copy := MeshInstance3D.new()
	copy.mesh = baked
	var depth := ShaderMaterial.new()
	depth.shader = DEPTH_SHADER
	var colour := ShaderMaterial.new()
	colour.shader = GHOST_SHADER
	colour.set_shader_parameter(&"albedo_texture", Plush.ALBEDO)
	colour.set_shader_parameter(&"tint_colour", AFTERIMAGE_TINT)
	colour.set_shader_parameter(&"tint_amount", 0.6)
	colour.set_shader_parameter(&"alpha", AFTERIMAGE_ALPHAS[0])
	depth.next_pass = colour
	copy.material_override = depth
	copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(copy)
	copy.global_transform = plush.mesh.global_transform
	afterimages.push_front({"node": copy, "age": 0.0, "colour": colour})
	while afterimages.size() > AFTERIMAGE_ALPHAS.size():
		var old: Dictionary = afterimages.pop_back()
		(old["node"] as Node).queue_free()


func _age_afterimages(delta: float) -> void:
	for i in range(afterimages.size() - 1, -1, -1):
		var a := afterimages[i]
		a["age"] += delta
		var k: float = a["age"] / AFTERIMAGE_LIFE
		if k >= 1.0:
			(a["node"] as Node).queue_free()
			afterimages.remove_at(i)
		else:
			var rank_alpha: float = AFTERIMAGE_ALPHAS[mini(i, AFTERIMAGE_ALPHAS.size() - 1)]
			(a["colour"] as ShaderMaterial).set_shader_parameter(&"alpha", rank_alpha * (1.0 - smoothstep(0.55, 1.0, k)))


## The curve's fastest speed, in metres per second, chosen so the whole roll still covers ROLL_DISTANCE.
func _peak_speed() -> float:
	var area := 0.0
	var steps := 200
	for i in steps:
		area += speed_curve.sample((i + 0.5) / steps) / steps
	return ROLL_DISTANCE / (ROLL_SECONDS * area)


func _make_curve() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0.0, 1.0), 0.0, -0.6)
	c.add_point(Vector2(0.35, 0.78), -0.9, -1.4)
	c.add_point(Vector2(1.0, 0.0), -1.0, 0.0)
	return c


static func _add_actions() -> void:
	if InputMap.has_action(&"roll"):
		return
	InputMap.add_action(&"roll")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	InputMap.action_add_event(&"roll", key)
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	InputMap.action_add_event(&"roll", pad)
