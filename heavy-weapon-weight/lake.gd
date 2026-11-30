extends Node3D
## A frozen lake at dawn. Two plushes in woolly hats hold the same giant mallet in both hands and
## swing it at an ice tile, and the tile cracks the same way under both: the damage is one number.
## Only the timing differs. The left holder swings with a plain linear Tween. The right holder
## stacks four parts on top of it, one per stage: it hesitates (a lift and a hold), it accelerates
## (an ease-in swing), it lands (a few frames of hit-stop, a camera jolt and a ring of snow dust)
## and it is hard to lift (the head stays buried for a beat, then a slow haul back). Everything the
## demo's script talks about is a constant here.

enum Stage { PLAIN, HESITATE, ACCELERATE, LAND, HAUL }

const Props := preload("res://props.gd")
const PLUSH_SCENE := preload("res://plush.tscn")
const WHACK := preload("res://sounds/light_whack.wav")
const CRACK := preload("res://sounds/ice_crack.wav")
const CREAK := preload("res://sounds/lift_creak.wav")
const CRUNCH := preload("res://sounds/haul_crunch.wav")
const SPLASH := preload("res://sounds/fish_splash.wav")
const STAGE_LABELS := [
	"Plain: the same swing on both sides", "1 · Hesitate: lift it back and hold it",
	"2 · Accelerate: an ease-in swing", "3 · Land it: freeze, jolt, a ring of dust",
	"4 · Hard to lift: buried, then a slow haul",
]

## Both holders deal this much damage, and the tile shows it the same way.
const DAMAGE := 25
## How far the cracks spread for each point of damage, and how long they take to spread.
const CRACK_PER_DAMAGE := 0.034
const CRACK_SECONDS := 0.22
## Both swings take this long, hammer from the top of the swing to the ice. Only the easing differs.
const SWING_SECONDS := 0.38
## The light holder: a linear swing, and a straight spring back.
const RECOIL_SECONDS := 0.24
## Part one, hesitate: lift the hammer back, then hold it there.
const LIFT_SECONDS := 0.55
const HOLD_SECONDS := 0.8
## Part three, land it: a few frames of hit-stop, a hard jolt of the camera and a ring of snow dust.
const HIT_STOP_SECONDS := 0.12
const CAMERA_JOLT := 0.3
const JOLT_SECONDS := 0.45
const DUST_PUFFS := 30
const DUST_RADIUS := 1.05
const DUST_SECONDS := 1.15
const CHIPS := 14
const CHIP_SECONDS := 0.9
## The damage number floats up this far (metres) and fades, in this long.
const READOUT_RISE := 0.45
const READOUT_SECONDS := 0.7
## Part four, hard to lift: the head stays buried for a beat, then a slow haul back.
const BURY_SECONDS := 0.07
const BURIED_SECONDS := 0.75
const HAUL_SECONDS := 1.5
## The fish under each hole. A light swing barely stirs it; a hard landing startles it out.
const FISH_TWITCH := 0.35
const LEAP_HEIGHT := 0.95
const LEAP_SECONDS := 0.9
## Where everyone stands: the holders in the back corners, turned in a little, the tiles in front.
const LANE_X := 1.3
const LANE_Z := -0.8
const LANE_YAW := 36.0
const TILE_OFFSET := Vector3(-0.15, 0.0, 0.3)
const HOLE_OFFSET := Vector3(0.0, 0.0, 0.34)
const SEED := 20261130

@export var stage: Stage = Stage.HAUL
## Whether a landing also jolts the camera, raises the ring and startles the fish. Off, the
## heavy swing changes nothing but its timing.
@export var impact_extras := true
@export var look_at_point := Vector3(0.0, 0.75, 0.25)

@onready var camera: Camera3D = $Camera3D
@onready var guide: CanvasLayer = $Guide
@onready var stage_label: Label = $Guide/Stage
@onready var scenery: Node3D = $Scenery
@onready var effects: Node3D = $Effects

var light: Lane
var heavy: Lane
var epoch := 0
var jolt_tween: Tween
var labels: Array[Label3D] = []


func _ready() -> void:
	camera.look_at(look_at_point)
	$Key.look_at_from_position(Vector3(-8.0, 3.6, 9.0), Vector3.ZERO)
	$Rim.look_at_from_position(Vector3(6.0, 4.0, -9.0), Vector3.ZERO)
	light = _make_lane(-1.0, 0.0, Props.make_woolly_hat(Color("#e8464a"), Color("#fff1d6"), Color("#fff1d6")), "light")
	heavy = _make_lane(1.0, 0.46, Props.make_woolly_hat(Color("#27a9a1"), Color("#ffd75e"), Color("#ffd75e")), "heavy")
	reset_lake()


func _make_lane(side: float, hue: float, hat: Node3D, label: String) -> Lane:
	var lane := Lane.new()
	lane.name = label.capitalize()
	lane.position = Vector3(side * LANE_X, 0.0, LANE_Z)
	lane.rotation_degrees.y = -side * LANE_YAW
	add_child(lane)
	lane.setup(side, PLUSH_SCENE, hue, hat, SEED + int(side * 7.0), scenery)
	var strike := lane.strike_point()
	var inward := Vector3(-side, 0.0, 1.0)
	var centre := strike + TILE_OFFSET * inward
	lane.place_tile(strike, centre, centre + HOLE_OFFSET)
	var tag := Label3D.new()
	tag.text = "linear tween" if label == "light" else "weighted"
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 44
	tag.pixel_size = 0.004
	tag.outline_size = 16
	tag.no_depth_test = true
	tag.top_level = true
	tag.position = Vector3(centre.x, 0.05, centre.z + 0.8)
	lane.add_child(tag)
	labels.append(tag)
	return lane


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: Key = event.physical_keycode
	if key >= KEY_0 and key <= KEY_4:
		stage = (key - KEY_0) as Stage
		reset_lake()
	elif key == KEY_R:
		reset_lake()
	elif key == KEY_H:
		guide.visible = not guide.visible
	elif key == KEY_E:
		impact_extras = not impact_extras
		reset_lake()
	elif key == KEY_SPACE:
		swing_both()
	elif key == KEY_LEFT:
		swing_light()
	elif key == KEY_RIGHT:
		swing_heavy()


## Both holders swing on the same press: same hammer, same damage, only the timing differs.
func swing_both() -> void:
	swing_light()
	swing_heavy()


## The light holder: a plain linear tween from the guard to the ice, and a straight spring back.
func swing_light() -> void:
	if light.tween != null and light.tween.is_running():
		return
	var tween := create_tween()
	light.tween = tween
	tween.tween_property(light, "phase", 1.0, SWING_SECONDS).set_trans(Tween.TRANS_LINEAR)
	tween.tween_callback(contact.bind(light, false))


## The heavy holder: the same swing with four parts stacked on it, one per stage.
func swing_heavy() -> void:
	if heavy.tween != null and heavy.tween.is_running():
		return
	var tween := create_tween()
	heavy.tween = tween
	if stage >= Stage.HESITATE:
		tween.tween_callback(play_at.bind(CREAK, heavy.global_position + Vector3(0.0, 0.8, 0.0), -3.0))
		tween.tween_property(heavy, "lift", 1.0, LIFT_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_interval(HOLD_SECONDS)
	var swing := tween.tween_property(heavy, "phase", 1.0, SWING_SECONDS)
	if stage >= Stage.ACCELERATE:
		swing.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_callback(contact.bind(heavy, true))


## The mallet meets the ice. Both sides do the same damage; the heavy side adds the landing.
func contact(lane: Lane, weighted: bool) -> void:
	var mine := epoch
	var point := lane.strike_point()
	var landing := weighted and stage >= Stage.LAND
	play_at(CRACK if weighted else WHACK, point, -1.0 if weighted else -4.0)
	if landing:
		# Beat one of the landing: freeze the hit for a few frames.
		await get_tree().create_timer(HIT_STOP_SECONDS, false).timeout
		if mine != epoch:
			return
	deal_damage(lane)
	if landing and impact_extras:
		kick_camera()
		lane.dust_ring(point, DUST_PUFFS, DUST_RADIUS, DUST_SECONDS)
		lane.ice_chips(point, CHIPS, CHIP_SECONDS)
		startle_fish(lane, true)
	else:
		startle_fish(lane, false)
	if weighted and stage >= Stage.HAUL:
		await haul(lane)
	else:
		recoil(lane)


## Same damage on both sides: the readout shows it, and the cracks spread by it.
func deal_damage(lane: Lane) -> void:
	lane.readout.text = "-%d" % DAMAGE
	lane.readout.visible = true
	lane.readout.global_position = lane.readout_home
	lane.readout.modulate.a = 1.0
	lane.readout.outline_modulate.a = 0.9
	lane.readout.scale = Vector3.ONE * 0.5
	var tween := create_tween().set_parallel()
	tween.tween_property(lane, "crack", float(DAMAGE) * CRACK_PER_DAMAGE, CRACK_SECONDS) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(lane.readout, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# The number floats up and fades quickly, so it never sits on the impact.
	tween.tween_property(lane.readout, "global_position:y", lane.readout_home.y + READOUT_RISE, READOUT_SECONDS) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(lane.readout, "modulate:a", 0.0, READOUT_SECONDS * 0.6).set_delay(READOUT_SECONDS * 0.4)
	tween.tween_property(lane.readout, "outline_modulate:a", 0.0, READOUT_SECONDS * 0.6).set_delay(READOUT_SECONDS * 0.4)
	tween.chain().tween_callback(func() -> void: lane.readout.visible = false)


## A light holder springs straight back.
func recoil(lane: Lane) -> void:
	var tween := create_tween()
	lane.tween = tween
	tween.tween_property(lane, "phase", 0.0, RECOIL_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(lane, "lift", 0.0, RECOIL_SECONDS)


## Part four: the head stays buried for a beat, then a slow, heaving haul back.
func haul(lane: Lane) -> void:
	var mine := epoch
	var tween := create_tween()
	lane.tween = tween
	tween.tween_property(lane, "bury", 1.0, BURY_SECONDS)
	tween.tween_callback(play_at.bind(CRUNCH, lane.strike_point(), -2.0)).set_delay(BURIED_SECONDS)
	tween.tween_property(lane, "heave", 1.0, 0.25)
	tween.tween_property(lane, "phase", 0.0, HAUL_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(lane, "bury", 0.0, HAUL_SECONDS * 0.3)
	tween.parallel().tween_property(lane, "lift", 0.0, HAUL_SECONDS)
	tween.tween_property(lane, "heave", 0.0, 0.5)
	await tween.finished
	if mine != epoch:
		return


## The fish under the hole: a light swing barely stirs it, a hard landing startles it out of the hole.
func startle_fish(lane: Lane, leaps: bool) -> void:
	if leaps:
		lane.fish_leap(LEAP_HEIGHT, LEAP_SECONDS, Vector3(0.0, 0.0, 0.35))
		var mine := epoch
		get_tree().create_timer(LEAP_SECONDS * 0.92, false).timeout.connect(func() -> void:
			if mine == epoch:
				play_at(SPLASH, lane.hole.global_position, -4.0))
	else:
		lane.fish_twitch(FISH_TWITCH)


## A hard jolt of the camera that dies away.
func kick_camera() -> void:
	if jolt_tween != null:
		jolt_tween.kill()
	jolt_tween = create_tween()
	jolt_tween.tween_method(func(u: float) -> void:
		var fade := pow(1.0 - u, 2.0)
		camera.v_offset = -CAMERA_JOLT * cos(u * PI * 3.0) * fade
		camera.h_offset = CAMERA_JOLT * 0.45 * sin(u * PI * 5.0) * fade, 0.0, 1.0, JOLT_SECONDS)
	jolt_tween.tween_callback(func() -> void:
		camera.v_offset = 0.0
		camera.h_offset = 0.0)


func reset_lake() -> void:
	epoch += 1
	if jolt_tween != null:
		jolt_tween.kill()
	camera.h_offset = 0.0
	camera.v_offset = 0.0
	for lane in [light, heavy]:
		lane.reset_lane()
	stage_label.text = STAGE_LABELS[stage] + ("" if impact_extras else "  (no jolt, ring or fish)")


func play_at(stream: AudioStream, point: Vector3, volume_db := 0.0) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = volume_db
	effects.add_child(player)
	player.global_position = point
	player.finished.connect(player.queue_free)
	player.play()
	return player
