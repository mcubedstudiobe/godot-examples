class_name Hero
extends Plush
## The player's plush. It dashes along the path, ducks under the swinging log, hops the dropping log, and takes a knock when a hazard catches it. At the
## checkpoint it stops and its state shows how calm it feels (`calm`, 0 to 1, set by the lesson): tense it hunches with its fists up, eyes wide, breathing
## quick, bouncing a little on its toes, its eyes darting from side to side; at ease its shoulders drop, it breathes out and, on the sit key, it sits on the landing's
## step. The Runner body moves it; this node only decides how the plush carries itself. It reacts, it never dances.

const SCALE := 0.82
const SIT_LIFT := -0.3
## Paws, in the plush's own space (+Y up, +Z in front, +X to its left): fists up at the chest, hanging at the sides, resting in the lap, swinging as it
## runs, tucked as it ducks, flung up as it hops or staggers.
const FIST_L := Vector3(0.42, 0.56, 0.36)
const FIST_R := Vector3(-0.42, 0.56, 0.38)
const SIDE_L := Vector3(0.52, 0.16, 0.04)
const SIDE_R := Vector3(-0.52, 0.16, 0.04)
const LAP_L := Vector3(0.27, 0.3, 0.55)
const LAP_R := Vector3(-0.27, 0.3, 0.55)
const RUN_L := Vector3(0.36, 0.5, 0.14)
const RUN_R := Vector3(-0.36, 0.5, 0.14)
const RUN_SWING := 0.26
const DUCK_L := Vector3(0.3, 0.45, 0.4)
const DUCK_R := Vector3(-0.3, 0.45, 0.4)
const AIR_L := Vector3(0.5, 0.82, 0.18)
const AIR_R := Vector3(-0.5, 0.82, 0.18)
const KNOCK_L := Vector3(0.56, 0.78, 0.12)
const KNOCK_R := Vector3(-0.56, 0.78, 0.12)
## While tense the eyes dart from side to side, the head following a little behind: how far the head turns at most, in degrees (its face stays toward the camera), and how long
## the darting pattern takes to repeat.
const DART_DEGREES := 9.0
const DART_SECONDS := 1.1
## How high the body bounces on its toes while it is tense, and how often.
const BOUNCE_HEIGHT := 0.035
const BOUNCE_RATE := 1.5
## How long the breath out takes once it is calm.
const EXHALE_SECONDS := 1.5

var sit := SitModifier.new()
var clock := 0.0
## What the Runner tells it each tick.
var speed_share := 0.0
var crouch := 0.0
var height := 0.0
var vy := 0.0
var stagger := 0.0
var seated := 0.0
## What the lesson tells it: 0 tense, 1 at ease.
var calm := 0.0
var exhale_left := 0.0
var exhaled := false
var glance := 0.0
var eyes := 0.0
var current_clip := &""


func _dress() -> void:
	scale = Vector3.ONE * SCALE
	tint.set_shader_parameter(&"outfit", 2)
	tint.set_shader_parameter(&"rim_colour", Vector3(1.0, 0.72, 0.5))
	tint.set_shader_parameter(&"glow_scale", 0.6)
	tint.set_shader_parameter(&"rim_strength", 0.4)
	motion.arm_stretch = 1.6
	for clip: StringName in [&"walk", &"run", &"fall"]:
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	skeleton.add_child(sit)
	sit.process_mode = Node.PROCESS_MODE_ALWAYS
	reset_pose()


func reset_pose() -> void:
	clock = 0.0
	speed_share = 0.0
	crouch = 0.0
	height = 0.0
	vy = 0.0
	stagger = 0.0
	seated = 0.0
	calm = 0.0
	exhale_left = 0.0
	exhaled = false
	glance = 0.0
	eyes = 0.0
	current_clip = &""
	sit.weight = 0.0
	motion.reset()
	motion.arm_stretch = 1.6
	motion.hand_l = FIST_L
	motion.hand_r = FIST_R
	motion.elbow_l = Vector3(0.9, -0.5, -0.2)
	motion.elbow_r = Vector3(-0.9, -0.5, -0.2)
	_play(&"idle")


func _play(clip: StringName, blend := 0.15) -> void:
	if current_clip != clip:
		current_clip = clip
		player.play(clip, blend)


## One step. The Runner has set speed_share, crouch, height, vy, stagger and seated; the lesson has set calm.
func step(delta: float) -> void:
	clock += delta
	var k := 1.0 - exp(-12.0 * delta)
	var tense := 1.0 - calm
	var running := speed_share > 0.05 and seated < 0.01
	var airborne := height > 0.03
	# The clip: feet on the ground follow the speed, feet in the air the jump and the fall.
	if seated > 0.01:
		_play(&"idle")
		player.speed_scale = 1.0
	elif airborne:
		_play(&"up" if vy > 0.0 else &"fall", 0.08)
		player.speed_scale = 1.0
	elif running:
		_play(&"walk" if crouch > 0.5 else &"run", 0.1)
		player.speed_scale = clampf(speed_share, 0.4, 1.3) * (0.9 if crouch > 0.5 else 1.0)
	else:
		_play(&"idle", 0.2)
		player.speed_scale = 1.0
	var phase := 0.0
	if running and player.current_animation_length > 0.0:
		phase = player.current_animation_position / player.current_animation_length * TAU
	# The paws: swing as it runs, tuck as it ducks, fly up in the air or a knock, fists at the chest when tense, at the sides when at ease, in the lap seated.
	var rest_l := FIST_L.lerp(SIDE_L, calm)
	var rest_r := FIST_R.lerp(SIDE_R, calm)
	var swing := sin(phase) * RUN_SWING
	var run_l := RUN_L + Vector3(0.0, 0.0, swing)
	var run_r := RUN_R + Vector3(0.0, 0.0, -swing)
	var want_l := rest_l
	var want_r := rest_r
	if running:
		want_l = run_l
		want_r = run_r
	if crouch > 0.35:
		want_l = want_l.lerp(DUCK_L, crouch)
		want_r = want_r.lerp(DUCK_R, crouch)
	if airborne:
		want_l = AIR_L
		want_r = AIR_R
	want_l = want_l.lerp(KNOCK_L, stagger)
	want_r = want_r.lerp(KNOCK_R, stagger)
	want_l = want_l.lerp(LAP_L, seated)
	want_r = want_r.lerp(LAP_R, seated)
	var lower := Vector3(0.0, SIT_LIFT * seated, 0.0)
	motion.hand_l = motion.hand_l.lerp(want_l + lower, k)
	motion.hand_r = motion.hand_r.lerp(want_r + lower, k)
	motion.elbow_l = motion.elbow_l.lerp(Vector3(0.9, -0.5, -0.2).lerp(Vector3(0.6, -1.0, -0.1), calm), k)
	motion.elbow_r = motion.elbow_r.lerp(Vector3(-0.9, -0.5, -0.2).lerp(Vector3(-0.6, -1.0, -0.1), calm), k)
	# The eyes dart while tense: left, right, right again, left, a pattern that never quite repeats. The pupils jump to each side at once and the head follows a
	# little behind and a little less, so the face stays toward the camera; nothing darts while it runs, when the eyes are on the path.
	var dart := signf(sin(clock * TAU / DART_SECONDS) + 0.7 * sin(clock * TAU * 2.3 / DART_SECONDS + 1.0))
	var watchful := tense * (1.0 if not running else 0.0) * (1.0 - seated)
	eyes = lerpf(eyes, dart * watchful, 1.0 - exp(-26.0 * delta))
	glance = lerpf(glance, dart * DART_DEGREES * watchful, 1.0 - exp(-10.0 * delta))
	# The body: quick shallow breaths and hunched shoulders while tense, a long slow breath and loose shoulders when at ease.
	var quick := sin(clock * TAU * 1.7) * tense
	var exhale := 0.0
	if calm >= 0.99 and not exhaled and seated < 0.01:
		exhaled = true
		exhale_left = EXHALE_SECONDS
	if exhale_left > 0.0:
		exhale_left = maxf(exhale_left - delta, 0.0)
		exhale = sin(PI * (1.0 - exhale_left / EXHALE_SECONDS))
	motion.strain = tense * 0.55 * (1.0 if not running else 0.0) + stagger * 0.5
	var lean := 4.0 * tense
	if running:
		lean = 9.0 + 3.0 * speed_share
	lean = lerpf(lean, -16.0, stagger)
	motion.lean = lerpf(motion.lean, lean * (1.0 - seated) + 6.0 * exhale, k)
	motion.bow = lerpf(motion.bow, 26.0 * crouch, k)
	motion.pitch = lerpf(motion.pitch, (-8.0 * tense + 2.0 * calm) + 9.0 * exhale - 10.0 * crouch - 6.0 * stagger, k)
	motion.look_yaw = lerpf(motion.look_yaw, glance, k)
	motion.gaze = eyes
	motion.tilt = lerpf(motion.tilt, 4.0 * sin(clock * 2.3) * tense + 8.0 * stagger * sin(clock * 22.0), k)
	motion.wide = lerpf(motion.wide, clampf(0.6 * tense + 0.5 * stagger, 0.0, 1.0), k)
	motion.lid = lerpf(motion.lid, 0.36 * calm * (1.0 - 0.7 * exhale) + 0.18 * seated, k)
	var bounce := pow(absf(sin(clock * PI * BOUNCE_RATE)), 2.0) * BOUNCE_HEIGHT * watchful
	motion.shift = Vector3(0.0, bounce - 0.035 * watchful + SIT_LIFT * seated - 0.03 * exhale - 0.2 * crouch + 0.012 * quick * (1.0 - seated) - 0.04 * calm * (1.0 - seated), 0.0)
	sit.weight = seated
	# The mouth: clenched teeth while tense, a small open "o" as it breathes out, a soft smile when at ease.
	var tight := Vector3(0.15, 0.026 + 0.012 * (0.5 + 0.5 * quick), 1.0)
	var easy := Vector3(0.14, 0.017, 0.0)
	var breath_out := Vector3(0.08, 0.07 * exhale, 0.0)
	var mouth_goal := tight.lerp(easy, calm).lerp(breath_out, clampf(exhale * 1.4, 0.0, 1.0))
	mouth_goal = mouth_goal.lerp(Vector3(0.12, 0.08, 1.0), stagger)
	mouth_now = mouth_now.lerp(mouth_goal, 1.0 - exp(-14.0 * delta))
	update_mouth()
