class_name Campfire
extends Node3D
## The lesson: four layers that make one spot in a night forest feel like home. Press 0 for the plain version, where the whole forest is lit
## by one neutral light, there is no fog, the fire burns steadily and the same wind blows everywhere. Then 1 to 4 add a layer each, on top
## of the one before. A layer eases in over BLEND_SECONDS, so you can watch it arrive.
##
##   1  temperature   the moonlight turns pale blue and the fire becomes the one orange light
##   2  clear air     volumetric fog fills the forest, then a fog volume with negative density, the size of the firelight, clears the camp
##   3  flicker       the fire light's energy wobbles with seeded noise, so the shadows breathe
##   4  sound         an Area3D round the camp crossfades the wind (outside) into a crackle and a soft melody (inside)

# ---- layer 1: temperature ----
const PLAIN_COLOUR := Color("#c9ccd4")
const MOON_COLOUR := Color("#86adff")
const FIRE_COLOUR := Color("#ff8a2e")
const AMBIENT_COLOUR := Color("#2c3f86")
const PLAIN_MOON_ENERGY := 1.5
const MOON_ENERGY := 1.8
const PLAIN_FIRE_ENERGY := 1.2
const FIRE_ENERGY := 3.4
## How much warm fill the fire gives the plushes (their shader adds it to the light on them, so a face turned from the flames still reads).
const FILL := 0.7
const MOON_DIRECTION := Vector3(-0.55, 0.55, 0.65)
# ---- layer 2: clear air ----
## The firelight reaches this far, in metres. The clearing's fog volume and the Area3D are the same size.
const FIRE_RANGE := 5.0
const FIRE_HEIGHT := 0.6
const FOG_DENSITY := 0.042
const MIST_DENSITY := 0.28
## A thin ordinary fog on top, so the far end of the forest fades into the haze instead of ending in a line.
const FAR_FOG_DENSITY := 0.012
const FOG_COLOUR := Color("#b2bbc9")
## The clearing's density: negative, and stronger than all the fog it has to cancel. How soft its edge is, and how long after the layer
## turns on it opens (so the fog fills the forest first, then the air clears).
const CLEAR_DENSITY := -3.0
const CLEAR_EDGE := 0.14
const CLEAR_DELAY_SECONDS := 5.0
const CLEAR_SECONDS := 3.6
## The negative density follows its progress cubed, so the air clears over most of CLEAR_SECONDS instead of all at once: the fog has to be
## cancelled before it shows, and a straight ramp would cancel all of it in the first frame or two.
const CLEAR_CURVE := 3.0
# ---- layer 3: flicker ----
const FLICKER_DEPTH := 0.4
const FLICKER_SPEED := 2.5
const FLICKER_SEED := 7
# ---- layer 4: sound ----
const WIND_DB := -10.0
const CRACKLE_DB := -9.0
const MELODY_DB := -16.0
const CROSSFADE_SECONDS := 1.8
# ---- all of them ----
const BLEND_SECONDS := 1.6

var stage := 0
var environment: Environment
var scenery: Scenery
var moon := DirectionalLight3D.new()
var fire := OmniLight3D.new()
var mist := FogVolume.new()
var clearing := FogVolume.new()
var area := Area3D.new()
var noise := FastNoiseLite.new()
var sky_material := ShaderMaterial.new()
var mist_material := ShaderMaterial.new()
var clearing_material := FogMaterial.new()
var wind := AudioStreamPlayer.new()
var crackle := AudioStreamPlayer.new()
var melody := AudioStreamPlayer.new()
## How far each layer has eased in, 0 to 1.
var layers: Array[float] = [0.0, 0.0, 0.0, 0.0]
var clock := 0.0
var air_clock := 0.0
var clear_mix := 0.0
var base_energy := PLAIN_FIRE_ENERGY
## True while the listener (the traveller) is inside the clearing's Area3D, and how far the sound has crossfaded to the camp.
var inside := false
var inside_mix := 0.0
var wind_amount := 1.0
var camp_amount := 0.0


func _ready() -> void:
	RenderingServer.global_shader_parameter_set(&"fire_pos", Scenery.FIRE_AT + Vector3(0.0, FIRE_HEIGHT, 0.0))
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_sky()
	_make_lights()
	_make_fog()
	_make_area()
	_make_sound()
	noise.seed = FLICKER_SEED
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.frequency = 0.45
	noise.fractal_octaves = 2
	reset()


## Start the stage over: every layer already where the stage puts it, the air and the sound as they are for a listener out in the fog.
func reset() -> void:
	clock = 0.0
	air_clock = CLEAR_DELAY_SECONDS if stage > 1 else 0.0
	clear_mix = 1.0 if stage > 1 else 0.0
	inside = false
	inside_mix = 0.0
	for i in layers.size():
		layers[i] = 1.0 if stage > i else 0.0
	_apply(0.0)


func set_stage(value: int) -> void:
	stage = value


func _physics_process(delta: float) -> void:
	clock += delta
	for i in layers.size():
		layers[i] = move_toward(layers[i], 1.0 if stage > i else 0.0, delta / BLEND_SECONDS)
	_apply(delta)


func _apply(delta: float) -> void:
	_temperature(layers[0])
	_air(layers[1], delta)
	_flicker(layers[2])
	_sound(layers[3], delta)


# ---- layer 1 ----
## One number, how far the temperature layer is on, takes every colour from neutral to its night colour.
func _temperature(t: float) -> void:
	moon.light_color = PLAIN_COLOUR.lerp(MOON_COLOUR, t)
	moon.light_energy = lerpf(PLAIN_MOON_ENERGY, MOON_ENERGY, t)
	environment.ambient_light_color = PLAIN_COLOUR.lerp(AMBIENT_COLOUR, t)
	environment.ambient_light_energy = lerpf(0.5, 0.9, t)
	fire.light_color = PLAIN_COLOUR.lerp(FIRE_COLOUR, t)
	base_energy = lerpf(PLAIN_FIRE_ENERGY, FIRE_ENERGY, t)
	sky_material.set_shader_parameter(&"moon_colour", Color(0.78, 0.8, 0.84).lerp(Color(0.62, 0.78, 1.0), t))
	sky_material.set_shader_parameter(&"horizon_colour", Color(0.1, 0.11, 0.14).lerp(Color(0.03, 0.05, 0.11), t))
	sky_material.set_shader_parameter(&"zenith_colour", Color(0.05, 0.055, 0.07).lerp(Color(0.012, 0.025, 0.09), t))


# ---- layer 2 ----
## Fog fills the forest as the layer eases in; the clearing's negative density opens a moment later, so you see both steps.
func _air(t: float, delta: float) -> void:
	environment.volumetric_fog_density = FOG_DENSITY * t
	environment.fog_density = FAR_FOG_DENSITY * t
	mist_material.set_shader_parameter(&"density", MIST_DENSITY * t)
	air_clock = air_clock + delta if stage > 1 else 0.0
	var open := stage > 1 and air_clock >= CLEAR_DELAY_SECONDS
	clear_mix = move_toward(clear_mix, 1.0 if open else 0.0, delta / CLEAR_SECONDS)
	clearing_material.density = CLEAR_DENSITY * pow(clear_mix, CLEAR_CURVE)


# ---- layer 3 ----
## The fire light's energy is its base energy times one plus a little seeded noise. At depth zero it is steady.
func _flicker(t: float) -> void:
	var wobble := noise.get_noise_1d(clock * FLICKER_SPEED)
	fire.light_energy = base_energy * (1.0 + FLICKER_DEPTH * t * wobble)
	scenery.set_flame_level(fire.light_energy / base_energy)
	RenderingServer.global_shader_parameter_set(&"fire_fill", FILL * layers[0] * fire.light_energy / FIRE_ENERGY)


# ---- layer 4 ----
## The Area3D says whether the listener is in the camp. The crossfade eases towards that over CROSSFADE_SECONDS and, with the layer on,
## the wind fades out as the crackle and the melody fade in (an equal-power crossfade, so the loudness holds through the middle).
func _sound(t: float, delta: float) -> void:
	inside_mix = move_toward(inside_mix, 1.0 if inside else 0.0, delta / CROSSFADE_SECONDS)
	camp_amount = inside_mix * t
	wind_amount = cos(camp_amount * PI * 0.5)
	wind.volume_db = WIND_DB + linear_to_db(maxf(wind_amount, 0.0001))
	crackle.volume_db = CRACKLE_DB + linear_to_db(maxf(sin(camp_amount * PI * 0.5), 0.0001))
	melody.volume_db = MELODY_DB + linear_to_db(maxf(sin(camp_amount * PI * 0.5), 0.0001))


func _on_body(body: Node3D, entered: bool) -> void:
	var traveller := body as Traveller
	if traveller != null:
		inside = entered
		traveller.warm = entered


# ---- building the pieces ----
func _make_sky() -> void:
	sky_material.shader = load("res://sky.gdshader")
	sky_material.set_shader_parameter(&"moon_direction", MOON_DIRECTION)
	var sky := Sky.new()
	sky.sky_material = sky_material
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED


func _make_lights() -> void:
	moon.basis = Basis.looking_at(-MOON_DIRECTION.normalized())
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 26.0
	moon.light_volumetric_fog_energy = 3.6
	add_child(moon)
	fire.position = Scenery.FIRE_AT + Vector3(0.0, FIRE_HEIGHT, 0.0)
	fire.omni_range = FIRE_RANGE
	fire.omni_attenuation = 2.4
	fire.shadow_enabled = true
	fire.shadow_blur = 1.4
	fire.light_volumetric_fog_energy = 0.5
	add_child(fire)


func _make_fog() -> void:
	environment.volumetric_fog_enabled = true
	environment.volumetric_fog_density = 0.0
	environment.volumetric_fog_albedo = FOG_COLOUR
	environment.volumetric_fog_emission = Color.BLACK
	environment.volumetric_fog_anisotropy = 0.0
	environment.volumetric_fog_length = 30.0
	environment.volumetric_fog_ambient_inject = 0.12
	environment.fog_enabled = true
	environment.fog_light_color = Color("#161c2b")
	environment.fog_sky_affect = 0.0
	environment.fog_density = 0.0
	mist_material.shader = load("res://mist.gdshader")
	mist_material.set_shader_parameter(&"albedo", FOG_COLOUR)
	mist.shape = RenderingServer.FOG_VOLUME_SHAPE_WORLD
	mist.material = mist_material
	add_child(mist)
	# The clearing: a sphere as wide as the firelight reaches (twice its range, since the range is a radius), with negative density.
	clearing_material.density = 0.0
	clearing_material.edge_fade = CLEAR_EDGE
	clearing.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	clearing.size = Vector3.ONE * FIRE_RANGE * 2.0
	clearing.material = clearing_material
	clearing.position = fire.position
	add_child(clearing)


func _make_area() -> void:
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = FIRE_RANGE
	shape.shape = sphere
	area.add_child(shape)
	area.position = fire.position
	area.body_entered.connect(_on_body.bind(true))
	area.body_exited.connect(_on_body.bind(false))
	add_child(area)


func _make_sound() -> void:
	for pair in [[wind, "res://sounds/wind.wav"], [crackle, "res://sounds/crackle.wav"], [melody, "res://sounds/melody.wav"]]:
		var player: AudioStreamPlayer = pair[0]
		player.stream = load(pair[1])
		player.volume_db = -80.0
		add_child(player)
		player.play()
