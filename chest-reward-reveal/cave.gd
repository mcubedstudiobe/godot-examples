extends Node3D
## A pirate's treasure cave. A plush in a tricorn opens a chest. The plain version flips the lid and
## the sword just lies there. The full version builds the reveal in four steps, one per stage:
##
##   1 the tease:  the lid bumps twice before anyone touches the chest;
##   2 the light:  the lid lifts a few degrees, a light switches on inside it, the cave darkens and
##                 gold light spills out;
##   3 the pause:  the tree is paused, and only the chest, the hero and the reward keep running;
##   4 the reward: the sword floats up, turns once, is caught on the hero's BoneAttachment3D and held
##                 out to the camera, a little fanfare plays, and the tree is unpaused.
##
## Everything the video talks about is a constant here.

enum Stage { PLAIN, TEASE, LIGHT, PAUSE, REWARD }

const Props := preload("res://props.gd")
const BUMP := preload("res://sounds/lid_bump.wav")
const CREAK := preload("res://sounds/lid_creak.wav")
const SHIMMER := preload("res://sounds/light_shimmer.wav")
const FANFARE := preload("res://sounds/fanfare.wav")
const STAGE_LABELS := [
	"Plain: the lid flips open and the sword just lies there", "1 · The tease: the lid bumps, twice",
	"2 · The light: a gap, a light inside, the cave darkens", "3 · The pause: the tree stops, three nodes keep going",
	"4 · The reward: it floats, turns once, and is caught",
]

## Step one, the tease: the lid bumps twice before anyone touches it.
const BUMPS := 2
const BUMP_DEGREES := 6.0
const FIRST_BUMP_AT := 0.7
const BUMP_GAP := 1.45
## After the last bump the chest waits, so the lid is still before it lifts.
const TEASE_REST := 2.2
## Step two, the light: the lid lifts a few degrees, a light comes on inside and the cave darkens.
const LID_GAP_DEGREES := 8.0
const LID_GAP_SECONDS := 0.7
## The light comes on this long after the lid cracks, and the room darkens this long after that.
const LIGHT_DELAY := 1.9
const LIGHT_SECONDS := 0.8
const DIM_DELAY := 2.9
const DIM_SECONDS := 1.4
const AFTER_DIM := 0.6
## How much of the daylight is left while the chest is lit.
const DIM_LEVEL := 0.22
## Step three, the pause: how long the world waits in the plain pause demo (stage 3).
const PAUSE_BEAT := 2.2
## Step four, the reward: it floats up, turns once, is caught, and the fanfare plays.
## A beat after the lid flips before the sword starts to float, and after the catch before the fanfare.
const REWARD_BEAT := 0.7
const FANFARE_BEAT := 1.4
const FLOAT_HEIGHT := 1.0
const FLOAT_SECONDS := 0.95
const TURNS := 1
const TURN_SECONDS := 1.3
const CATCH_SECONDS := 0.6
const HOLD_SECONDS := 2.7
const UNDIM_SECONDS := 1.6
## The plain open: a short beat, then the lid flips.
const PLAIN_BEAT := 0.9
const LOOK_AT := Vector3(-0.2, 1.0, 0.0)

@export var stage: Stage = Stage.REWARD

@onready var camera: Camera3D = $Camera3D
@onready var environment: Environment = $WorldEnvironment.environment
@onready var shaft: SpotLight3D = $Shaft
@onready var rim: SpotLight3D = $Rim
@onready var fill: OmniLight3D = $Fill
@onready var bounce: OmniLight3D = $Bounce
@onready var chest: Chest = $Chest
@onready var hero: Hero = $Hero
@onready var reward: Node3D = $Reward
@onready var guide: CanvasLayer = $Guide
@onready var stage_label: Label = $Guide/Stage

var run: Tween
var busy := false
var sword_steel: StandardMaterial3D
var sword_halo: MeshInstance3D
var shaft_energy := 0.0
var rim_energy := 0.0
var fill_energy := 0.0
var bounce_energy := 0.0
var ambient_energy := 0.0
var fog_density := 0.0
## How strongly the sword glows: its steel, and the halo round it.
var sword_glow := 0.0:
	set(value):
		sword_glow = value
		if sword_steel != null:
			sword_steel.emission_energy_multiplier = value * 0.9
			sword_halo.set_instance_shader_parameter(&"alpha", value * 0.8)
## 0 is full daylight, 1 is the cave at its darkest.
var dim := 0.0:
	set(value):
		dim = value
		_apply_dim()


func _ready() -> void:
	# The pause. Everything in the cave is pausable, so it stops with the tree, except these three:
	# the chest, the hero and the reward keep running while the rest waits.
	chest.process_mode = Node.PROCESS_MODE_ALWAYS
	hero.process_mode = Node.PROCESS_MODE_ALWAYS
	reward.process_mode = Node.PROCESS_MODE_ALWAYS
	camera.look_at(LOOK_AT)
	shaft.look_at_from_position(Vector3(-0.2, 6.6, 0.2), Vector3(-0.2, 0.0, 0.2), Vector3.FORWARD)
	rim.look_at_from_position(Vector3(-2.8, 3.4, -3.4), Vector3(-0.9, 1.0, 0.1))
	shaft_energy = shaft.light_energy
	rim_energy = rim.light_energy
	fill_energy = fill.light_energy
	bounce_energy = bounce.light_energy
	ambient_energy = environment.ambient_light_energy
	fog_density = environment.volumetric_fog_density
	var sword := Props.make_sword()
	reward.add_child(sword)
	sword_steel = sword.get_meta(&"steel")
	sword_halo = sword.get_node("Halo")
	# Only the chest, the hero and the sword are lit by the soft light from the camera's side.
	for node: Node in [chest, hero, reward]:
		_light_layer(node)
	reset_cave()


## Put a node's meshes on the second visual layer, which the fill light also lights.
func _light_layer(node: Node) -> void:
	if node is VisualInstance3D:
		(node as VisualInstance3D).layers |= 2
	for child in node.get_children():
		_light_layer(child)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: Key = event.physical_keycode
	if key >= KEY_0 and key <= KEY_4:
		stage = (key - KEY_0) as Stage
		reset_cave()
	elif key == KEY_R:
		reset_cave()
	elif key == KEY_H:
		guide.visible = not guide.visible
	elif key == KEY_SPACE:
		open_chest()


## Open the chest: the plain version, plus one more step for each stage.
func open_chest() -> void:
	if busy:
		return
	busy = true
	# The steps are one Tween bound to the chest, which keeps running through the pause.
	run = chest.create_tween()
	if stage == Stage.PLAIN:
		run.tween_interval(PLAIN_BEAT)
		run.tween_callback(_flip_plain)
		run.tween_interval(1.2)
		run.tween_callback(func() -> void: busy = false)
		return
	_tease(run)
	if stage == Stage.TEASE:
		run.tween_callback(_flip_plain)
		run.tween_interval(1.2)
		run.tween_callback(func() -> void: busy = false)
		return
	_light(run)
	if stage == Stage.LIGHT:
		run.tween_interval(0.9)
		run.tween_callback(_flip_plain)
		run.tween_interval(1.2)
		run.tween_callback(func() -> void: busy = false)
		return
	run.tween_callback(_pause_the_game)
	run.tween_interval(PAUSE_BEAT)
	if stage == Stage.PAUSE:
		run.tween_callback(_unpause_the_game)
		run.tween_callback(_flip_plain)
		run.tween_interval(1.2)
		run.tween_callback(func() -> void: busy = false)
		return
	_reward(run)
	run.tween_callback(_unpause_the_game)
	run.tween_interval(1.4)
	run.tween_callback(func() -> void: busy = false)


## Step one: something inside bumps the lid, twice, before anyone touches it.
func _tease(tween: Tween) -> void:
	tween.tween_interval(FIRST_BUMP_AT)
	for i in BUMPS:
		tween.tween_callback(_bump.bind(i))
		tween.tween_interval(BUMP_GAP)
	tween.tween_interval(TEASE_REST)


func _bump(index: int) -> void:
	chest.bump(BUMP_DEGREES)
	_play(BUMP, chest.global_position + Vector3(0.0, 0.5, 0.2), -3.0)
	if index == 0:
		hero.hop_back()


## Step two: the lid lifts a few degrees, a light switches on inside it and the cave darkens, so the
## gold light spills out into the dark.
func _light(tween: Tween) -> void:
	tween.tween_callback(_crack_the_lid)
	tween.tween_interval(LIGHT_DELAY)
	tween.tween_callback(_light_inside)
	tween.tween_interval(DIM_DELAY)
	tween.tween_callback(_darken)
	tween.tween_interval(DIM_SECONDS + AFTER_DIM)


func _crack_the_lid() -> void:
	chest.crack(LID_GAP_DEGREES, LID_GAP_SECONDS)
	_play(CREAK, chest.global_position + Vector3(0.0, 0.5, 0.2), -4.0)


## A light comes on inside the chest and gold light spills out through the crack.
func _light_inside() -> void:
	chest.light_up(LIGHT_SECONDS)
	chest.burst()
	hero.lean_in()
	_play(SHIMMER, chest.global_position + Vector3(0.0, 0.6, 0.3), -5.0)


## The cave darkens, so the gold light is what is left.
func _darken() -> void:
	var darken := create_tween()
	darken.tween_property(self, "dim", 1.0, DIM_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Step three: pause the game. Anything that is not the chest, the hero or the reward waits.
func _pause_the_game() -> void:
	get_tree().paused = true


func _unpause_the_game() -> void:
	get_tree().paused = false
	_relight()


## The daylight comes back, and the gold light and the sword's glow die down.
func _relight() -> void:
	var brighten := create_tween().set_parallel()
	brighten.tween_property(self, "dim", 0.0, UNDIM_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	brighten.tween_property(self, "sword_glow", 0.0, UNDIM_SECONDS)
	chest.light_down(UNDIM_SECONDS)


## Step four: the lid flips wide, the sword floats up and turns once, the hero catches it and holds
## it out to the camera, and a little fanfare plays. The caller then unpauses.
func _reward(tween: Tween) -> void:
	var start := reward.global_transform
	var float_at := chest.global_position + Vector3(0.05, FLOAT_HEIGHT, 0.15)
	tween.tween_callback(chest.flip_open)
	tween.tween_callback(chest.burst)
	tween.tween_callback(hero.face.bind(Hero.FACING_CAMERA, 1.1))
	tween.tween_callback(_play.bind(CREAK, chest.global_position + Vector3(0.0, 0.5, 0.2), -4.0))
	tween.tween_interval(REWARD_BEAT)
	# It floats up out of the chest, from lying flat to standing upright, glowing as it comes.
	tween.tween_method(_rise.bind(start, float_at), 0.0, 1.0, FLOAT_SECONDS)
	# It turns once about its own blade while it hangs there.
	tween.tween_method(_turn.bind(float_at), 0.0, 1.0, TURN_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# The hero reaches, and the sword flies to its hands: caught.
	tween.tween_callback(hero.reach_for.bind(reward, CATCH_SECONDS))
	tween.tween_method(_fly.bind(float_at), 0.0, 1.0, CATCH_SECONDS)
	tween.tween_callback(hero.catch.bind(reward))
	tween.tween_interval(FANFARE_BEAT)
	tween.tween_callback(_play.bind(FANFARE, hero.global_position + Vector3(0.0, 1.0, 0.5), -2.0))
	tween.tween_callback(chest.burst)
	tween.tween_interval(HOLD_SECONDS)


func _rise(u: float, start: Transform3D, float_at: Vector3) -> void:
	var e := 1.0 - pow(1.0 - u, 3.0)
	reward.global_position = start.origin.lerp(float_at, e) + Vector3(0.0, sin(u * PI) * 0.12, 0.0)
	reward.global_basis = Basis(start.basis.get_rotation_quaternion().slerp(Quaternion.IDENTITY, e))
	sword_glow = e


func _turn(u: float, float_at: Vector3) -> void:
	reward.global_position = float_at + Vector3(0.0, sin(u * TAU) * 0.04, 0.0)
	reward.global_basis = Basis(Vector3.UP, TAU * TURNS * u)


func _fly(u: float, float_at: Vector3) -> void:
	var e := 1.0 - pow(1.0 - u, 2.0)
	var target := hero.hold_in_world()
	reward.global_position = float_at.lerp(target.origin, e)
	reward.global_basis = Basis(Quaternion.IDENTITY.slerp(target.basis.get_rotation_quaternion(), e))


func _flip_plain() -> void:
	chest.flip_open()
	if dim > 0.0:
		_relight()
	_play(CREAK, chest.global_position + Vector3(0.0, 0.5, 0.2), -4.0)
	if stage == Stage.PLAIN or stage == Stage.TEASE:
		hero.underwhelmed()


## Darken the cave: the daylight, the fill, the ambient light and the haze all fall together.
func _apply_dim() -> void:
	if shaft == null:
		return
	var left := 1.0 - dim * (1.0 - DIM_LEVEL)
	shaft.light_energy = shaft_energy * left
	fill.light_energy = fill_energy * left
	bounce.light_energy = bounce_energy * left
	rim.light_energy = rim_energy * lerpf(1.0, 0.45, dim)
	environment.ambient_light_energy = ambient_energy * left
	environment.volumetric_fog_density = fog_density * left


func reset_cave() -> void:
	if run != null:
		run.kill()
	get_tree().paused = false
	busy = false
	dim = 0.0
	sword_glow = 0.0
	chest.reset()
	hero.reset()
	# The sword goes back to lie in the chest.
	if reward.get_parent() != self and reward.get_parent() != null:
		reward.reparent(self, false)
	reward.global_transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)),
			chest.global_position + Chest.SWORD_REST)
	stage_label.text = STAGE_LABELS[stage]


func _play(stream: AudioStream, point: Vector3, volume_db := 0.0) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = volume_db
	chest.add_child(player)
	player.global_position = point
	player.finished.connect(player.queue_free)
	player.play()
