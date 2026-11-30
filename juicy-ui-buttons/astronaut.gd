class_name Astronaut
extends Node3D
## The plush in a little space helmet. It breathes and blinks all the time, and its head follows
## the button that is lit. It does a small happy hop when a button is pressed, droops while QUIT
## is lit, and cheers back up when QUIT is left. Nothing here freezes, and nothing dances.

const PLUSH_SCENE := preload("res://plush.tscn")
const GLASS := preload("res://glass.gdshader")

## How far the head turns toward a button, in degrees, and how fast it follows.
const LOOK_YAW := 30.0
const LOOK_PITCH := 24.0
const LOOK_TILT := 7.0
const LOOK_FOLLOW := 8.0
## The whole body leans and turns toward the lit button too, a few degrees at most.
const BODY_LEAN := 7.0
const BODY_TURN := 10.0
const BODY_ROLL := 4.0
## The helmet: its radius, and where its centre sits in the head bone's frame.
const HELMET_RADIUS := 0.66
const HELMET_CENTRE := Vector3(0.0, 0.22, 0.04)
## Where the glass ends at the bottom, as a fraction of the radius below the centre (negative).
const HELMET_CUT := -0.38
## A happy hop: how high, how long, and how far it squashes on landing.
const HOP_HEIGHT := 0.16
const HOP_TIME := 0.20
const LAND_SQUASH := 0.09
## The droop: the head sinks and tilts, the eyes half close and the body sags.
const SAD_LEAN := 16.0
const SAD_TILT := -9.0
const SAD_SQUINT := 0.55
const SAD_SINK := 0.035
const SAD_SAG := 0.06
const SAD_TIME := 0.55
## The cheer after QUIT is left: how long the wave clip runs before the idle pose returns.
const CHEER_SECONDS := 1.5

var plush: Plush
var motion: PlushMotion
var look := Vector2.ZERO
var look_now := Vector2.ZERO
var sad := 0.0:
	set(value):
		sad = value
var hop := 0.0:
	set(value):
		hop = value
		position.y = home.y + sin(hop * PI) * HOP_HEIGHT
var squash := 0.0:
	set(value):
		squash = value
		if plush != null:
			plush.scale = Vector3(1.0 + squash * 0.5, 1.0 - squash, 1.0 + squash * 0.5)
var wiggle := 0.0
var home := Vector3.ZERO
var tween: Tween
var sad_tween: Tween
var beacon: MeshInstance3D
var clock := 0.0


func _ready() -> void:
	home = position
	plush = PLUSH_SCENE.instantiate()
	add_child(plush)
	motion = plush.motion
	_build_helmet()


func _build_helmet() -> void:
	var head := BoneAttachment3D.new()
	head.bone_name = &"DEF-head"
	plush.skeleton.add_child(head)
	var dome := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = HELMET_RADIUS
	sphere.height = HELMET_RADIUS * 2.0
	sphere.radial_segments = 96
	sphere.rings = 48
	var glass := ShaderMaterial.new()
	glass.shader = GLASS
	glass.set_shader_parameter(&"cut", HELMET_CUT * HELMET_RADIUS)
	sphere.material = glass
	dome.mesh = sphere
	dome.position = HELMET_CENTRE
	head.add_child(dome)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color("#c9d3e6")
	metal.metallic = 0.85
	metal.roughness = 0.22
	# Two ear pods and an antenna with a blinking beacon.
	for side in [-1.0, 1.0]:
		var pod := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.11
		cyl.bottom_radius = 0.11
		cyl.height = 0.12
		cyl.material = metal
		pod.mesh = cyl
		pod.rotation_degrees.z = 90.0
		pod.position = HELMET_CENTRE + Vector3(side * HELMET_RADIUS * 0.98, -0.05, 0.0)
		head.add_child(pod)
		var lamp := MeshInstance3D.new()
		var lamp_mesh := SphereMesh.new()
		lamp_mesh.radius = 0.06
		lamp_mesh.height = 0.12
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color("#6fe8ff")
		glow.emission_enabled = true
		glow.emission = Color("#6fe8ff")
		glow.emission_energy_multiplier = 2.2
		lamp_mesh.material = glow
		lamp.mesh = lamp_mesh
		lamp.position = pod.position + Vector3(side * 0.07, 0.0, 0.0)
		head.add_child(lamp)
	var mast := MeshInstance3D.new()
	var mast_mesh := CylinderMesh.new()
	mast_mesh.top_radius = 0.018
	mast_mesh.bottom_radius = 0.018
	mast_mesh.height = 0.26
	mast_mesh.material = metal
	mast.mesh = mast_mesh
	mast.position = HELMET_CENTRE + Vector3(0.18, HELMET_RADIUS * 1.0 + 0.1, -0.05)
	mast.rotation_degrees.z = -10.0
	head.add_child(mast)
	beacon = MeshInstance3D.new()
	var bulb := SphereMesh.new()
	bulb.radius = 0.055
	bulb.height = 0.11
	var red := StandardMaterial3D.new()
	red.albedo_color = Color("#ff5a6e")
	red.emission_enabled = true
	red.emission = Color("#ff5a6e")
	red.emission_energy_multiplier = 2.0
	bulb.material = red
	beacon.mesh = bulb
	beacon.position = mast.position + Vector3(0.025, 0.14, 0.0)
	head.add_child(beacon)


func _process(delta: float) -> void:
	clock += delta
	look_now = look_now.lerp(look, 1.0 - exp(-LOOK_FOLLOW * delta))
	# At rest the head drifts a little, so it never sits dead still.
	var drift := Vector2(sin(clock * 0.7), sin(clock * 0.43 + 1.0)) * 0.12
	var aim := look_now + drift
	motion.look = aim.x * LOOK_YAW
	motion.lean = aim.y * LOOK_PITCH + sad * SAD_LEAN
	motion.tilt = clampf(aim.x, -1.0, 1.0) * LOOK_TILT + sad * SAD_TILT + wiggle
	motion.squint = maxf(sad * SAD_SQUINT, wiggle_squint)
	motion.rise = -sad * SAD_SINK
	# The eyes and the body go with the head: forward when the button is low, sideways when it is.
	motion.material.set_shader_parameter(&"gaze", aim.clamp(-Vector2.ONE, Vector2.ONE))
	rotation_degrees = Vector3(aim.y * BODY_LEAN, aim.x * BODY_TURN, -aim.x * BODY_ROLL)
	if sad > 0.0 and squash == 0.0 and plush != null:
		plush.scale = Vector3(1.0 + sad * SAD_SAG * 0.5, 1.0 - sad * SAD_SAG, 1.0 + sad * SAD_SAG * 0.5)
	beacon.visible = fmod(clock, 1.2) < 0.55


var wiggle_squint := 0.0


## Look toward a point on screen: `offset` is its distance from the plush's head in units of
## about half the screen's short side, x to the right and y down.
func look_toward(offset: Vector2) -> void:
	look = Vector2(clampf(offset.x, -1.0, 1.0), clampf(offset.y, -1.0, 1.0))


func look_ahead() -> void:
	look = Vector2.ZERO


## A small happy hop with a squash on landing, a head wiggle and happy, half-closed eyes.
func happy() -> void:
	if tween:
		tween.kill()
	tween = create_tween()
	tween.tween_property(self, "hop", 0.5, HOP_TIME * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, "wiggle_squint", 0.7, HOP_TIME * 0.5)
	tween.tween_property(self, "hop", 1.0, HOP_TIME * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "squash", LAND_SQUASH, 0.06)
	tween.parallel().tween_property(self, "wiggle", 6.0, 0.06)
	tween.tween_property(self, "squash", 0.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, "wiggle", 0.0, 0.3).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(self, "wiggle_squint", 0.0, 0.3)
	tween.tween_callback(func() -> void: hop = 0.0)


## Droop (QUIT is lit) or cheer back up (QUIT is left).
func set_sad(on: bool) -> void:
	if sad_tween:
		sad_tween.kill()
	sad_tween = create_tween()
	if on:
		sad_tween.tween_property(self, "sad", 1.0, SAD_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		return
	if sad < 0.05:
		return
	sad_tween.tween_property(self, "sad", 0.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	sad_tween.tween_callback(_cheer)


func _cheer() -> void:
	happy()
	plush.player.play(&"wave")
	get_tree().create_timer(CHEER_SECONDS).timeout.connect(_rest_pose)


func _rest_pose() -> void:
	plush.player.play(&"idle")
	plush.player.seek(plush.hold_at, true)
	plush.player.pause()


func reset() -> void:
	for t in [tween, sad_tween]:
		if t:
			t.kill()
	look = Vector2.ZERO
	look_now = Vector2.ZERO
	sad = 0.0
	hop = 0.0
	squash = 0.0
	wiggle = 0.0
	wiggle_squint = 0.0
	plush.scale = Vector3.ONE
	_rest_pose()
