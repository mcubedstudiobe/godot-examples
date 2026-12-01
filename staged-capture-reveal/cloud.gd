class_name Raincloud
extends Node3D
## A grumpy little raincloud: a soft grey puff of overlapping balls with a face, and a drizzle that falls from under it. The node's
## origin is the middle of the puff and its front is +Z, so turn it to face the camera. Its face is made of a few meshes whose
## numbers the lesson sets each tick:
##
##   brow    how far the brows slant, in degrees (positive is angry: the inner ends drop)
##   eyes    how open the eyes are, 0 (a line) to 1 (round)
##   curve   the mouth, -1 a deep frown to 1 a broad smile
##
## The puff bobs on its own clock (this node never pauses), and so does the drizzle, so a held game still shows a living cloud.

const CLOUD_SHADER := preload("res://cloud.gdshader")
const STREAK_SHADER := preload("res://streak.gdshader")
## The balls that make the puff: where each one is (x, y, z) and its radius, in metres at a scale of 1.
const PUFFS: Array[Vector4] = [
	Vector4(0.0, 0.0, 0.0, 0.225), Vector4(-0.2, -0.03, -0.03, 0.17), Vector4(0.2, -0.02, -0.03, 0.18), Vector4(-0.07, 0.16, -0.04, 0.17),
	Vector4(0.1, 0.15, -0.04, 0.15), Vector4(-0.12, -0.13, 0.03, 0.12), Vector4(0.12, -0.13, 0.03, 0.12), Vector4(0.0, 0.02, -0.12, 0.2),
]
const EYE_SPACING := 0.088
const EYE_HEIGHT := 0.035
const DROPS := 40
const SPLASHES := 14
const SPLASH_SIZE := 0.026
const SPLASH_HOP := 0.08
const SPLASH_COLOUR := Color(0.86, 0.94, 1.0)
const DROP_SPEED := 1.5
const DROP_LENGTH := 0.17
const DROP_WIDTH := 0.022

## The part that bobs: the puff and its face.
var visual := Node3D.new()
var eye_l := MeshInstance3D.new()
var eye_r := MeshInstance3D.new()
var pupil_l := MeshInstance3D.new()
var pupil_r := MeshInstance3D.new()
var brow_l := MeshInstance3D.new()
var brow_r := MeshInstance3D.new()
var mouth := MeshInstance3D.new()
var rain := MultiMeshInstance3D.new()
var splash := MultiMeshInstance3D.new()
var cloud_material := ShaderMaterial.new()
var dark := StandardMaterial3D.new()
var white := StandardMaterial3D.new()

var brow := 22.0
var eyes := 0.8
var curve := -0.8
var glance := Vector2.ZERO
## 0 to 1: how many drops fall. The drops fall to `rain_floor` (a height in the world) inside `rain_radius` of the cloud.
var drizzle := 1.0
var rain_floor := 0.0
var rain_radius := 0.17
var bob := 0.025
var clock := 0.0
var blink_in := 2.1
var blink := 0.0
var drawn_curve := 9.0
var scale_to := 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(visual)
	cloud_material.shader = CLOUD_SHADER
	dark.albedo_color = Color("#313a4d")
	dark.roughness = 0.7
	white.albedo_color = Color("#fbfbf6")
	white.roughness = 0.35
	var ball := SphereMesh.new()
	ball.radial_segments = 56
	ball.rings = 28
	ball.radius = 1.0
	ball.height = 2.0
	for p in PUFFS:
		var m := MeshInstance3D.new()
		m.mesh = ball
		m.material_override = cloud_material
		m.position = Vector3(p.x, p.y, p.z)
		m.scale = Vector3.ONE * p.w
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visual.add_child(m)
	_face()
	_drops()
	_pose_face()


func _face() -> void:
	var ball := SphereMesh.new()
	ball.radial_segments = 36
	ball.rings = 18
	ball.radius = 1.0
	ball.height = 2.0
	var capsule := CapsuleMesh.new()
	capsule.radius = 1.0
	capsule.height = 7.0
	capsule.radial_segments = 20
	for e in [eye_l, eye_r]:
		(e as MeshInstance3D).mesh = ball
		(e as MeshInstance3D).material_override = white
		(e as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visual.add_child(e)
	for p in [pupil_l, pupil_r]:
		(p as MeshInstance3D).mesh = ball
		(p as MeshInstance3D).material_override = dark
		(p as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visual.add_child(p)
	for b in [brow_l, brow_r]:
		(b as MeshInstance3D).mesh = capsule
		(b as MeshInstance3D).material_override = dark
		(b as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visual.add_child(b)
	mouth.material_override = dark
	mouth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.add_child(mouth)


func _drops() -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	multi.mesh = quad
	multi.instance_count = DROPS
	rain.multimesh = multi
	var material := ShaderMaterial.new()
	material.shader = STREAK_SHADER
	rain.material_override = material
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.top_level = true
	add_child(rain)
	rain.global_transform = Transform3D.IDENTITY
	# The splash: a few small bright droplets that hop up off whatever the rain lands on and fall back.
	var spray := MultiMesh.new()
	spray.transform_format = MultiMesh.TRANSFORM_3D
	var dot := QuadMesh.new()
	dot.size = Vector2.ONE
	spray.mesh = dot
	spray.instance_count = SPLASHES
	splash.multimesh = spray
	var spray_material := ShaderMaterial.new()
	spray_material.shader = STREAK_SHADER
	spray_material.set_shader_parameter("colour", SPLASH_COLOUR)
	spray_material.set_shader_parameter("strength", 1.0)
	splash.material_override = spray_material
	splash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	splash.top_level = true
	add_child(splash)
	splash.global_transform = Transform3D.IDENTITY


func _process(delta: float) -> void:
	clock += delta
	blink_in -= delta
	if blink_in <= 0.0:
		blink = 1.0
		blink_in = 2.4 + fmod(clock * 5.17, 1.7)
	blink = move_toward(blink, 0.0, delta * 8.0)
	visual.position = Vector3(0.0, sin(clock * 1.9) * bob, 0.0)
	_pose_face()
	_fall()


func _surface(x: float, y: float) -> float:
	return sqrt(maxf(PUFFS[0].w * PUFFS[0].w - x * x - y * y, 0.0001))


## Put the eyes, brows and mouth where the numbers say.
func _pose_face() -> void:
	var open := clampf(eyes * (1.0 - blink * 0.92), 0.04, 1.0)
	for side in [-1.0, 1.0]:
		var x: float = side * EYE_SPACING
		var eye := eye_l if side < 0.0 else eye_r
		var pupil := pupil_l if side < 0.0 else pupil_r
		var base := Vector3(x, EYE_HEIGHT, _surface(x, EYE_HEIGHT) - 0.012)
		eye.position = base
		eye.scale = Vector3(0.058, 0.058 * open, 0.03)
		pupil.position = base + Vector3(glance.x * 0.02, glance.y * 0.014 * open, 0.026 * (0.5 + 0.5 * open))
		pupil.scale = Vector3(0.027, 0.027 * minf(open * 1.4, 1.0), 0.012)
		pupil.visible = open > 0.12
		var brow_node := brow_l if side < 0.0 else brow_r
		var tilt: float = PI * 0.5 + side * deg_to_rad(brow)
		brow_node.position = Vector3(x * 1.06, EYE_HEIGHT + 0.055 + 0.03 * (open - 0.5) - 0.012 * clampf(brow / 24.0, 0.0, 1.0), _surface(x * 1.06, EYE_HEIGHT + 0.07) - 0.006)
		brow_node.rotation = Vector3(0.0, 0.0, tilt)
		brow_node.scale = Vector3(0.0145, 0.0145, 0.0145)
	if absf(curve - drawn_curve) > 0.02:
		drawn_curve = curve
		_mouth()


## The mouth is a thin tube along a parabola: a smile bows down at the middle with its ends up, a frown the other way.
func _mouth() -> void:
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	var steps := 11
	var half := 0.062
	for i in steps:
		var u := float(i) / float(steps - 1) * 2.0 - 1.0
		var x := u * half
		var y := -0.07 - drawn_curve * 0.034 * (1.0 - u * u) + drawn_curve * 0.004
		points.append(Vector3(x, y, _surface(x, y) + 0.003))
		radii.append(0.0085)
	mouth.mesh = Lathe.tube(points, radii, 8)


## Where the pupils look, as a point in the world: they turn toward it a little.
func look_at_world(point: Vector3) -> void:
	var local := to_local(point)
	glance = Vector2(clampf(local.x * 0.9, -1.0, 1.0), clampf((local.y - 0.1) * 0.9, -1.0, 1.0))


## Falling drops: each loops from just under the cloud down to `rain_floor`, on its own phase.
func _fall() -> void:
	var multi := rain.multimesh
	var centre := global_position
	var top := centre.y - 0.15 * scale.y
	var span := maxf(top - rain_floor, 0.06)
	for i in DROPS:
		var phase := fmod(clock * DROP_SPEED / span * 0.55 + float(i) * 0.6180339, 1.0)
		var around := float(i) * 2.399963
		var ring := sqrt(fmod(float(i) * 0.7548777 + 0.31, 1.0)) * rain_radius
		var at := Vector3(centre.x + cos(around) * ring, top - phase * span, centre.z + sin(around) * ring * 0.6)
		var shown := drizzle * smoothstep(0.0, 0.08, phase) * (1.0 - smoothstep(0.92, 1.0, phase))
		var on := 1.0 if float(i) / float(DROPS) < drizzle else 0.0
		var length := DROP_LENGTH * clampf(shown * on, 0.0, 1.0) * (0.8 + 0.4 * fmod(float(i) * 0.37, 1.0))
		var b := Basis(Vector3.RIGHT * DROP_WIDTH, Vector3.UP * maxf(length, 0.0001), Vector3.BACK)
		multi.set_instance_transform(i, Transform3D(b, at))
	_splash(centre)


## Splash droplets at the rain's floor: each hops up and out on its own phase and drops back, only while the drizzle is falling.
func _splash(centre: Vector3) -> void:
	var spray := splash.multimesh
	for j in SPLASHES:
		var phase := fmod(clock * 1.7 + float(j) * 0.6180339, 1.0)
		var across := (fmod(float(j) * 0.7548777 + 0.2, 1.0) - 0.5) * 2.0
		var side := -1.0 if j % 2 == 0 else 1.0
		var at := Vector3(centre.x + across * rain_radius + side * phase * 0.07, rain_floor + 4.0 * phase * (1.0 - phase) * SPLASH_HOP, centre.z + 0.02 + across * 0.02)
		var size := SPLASH_SIZE * (1.0 - 0.5 * phase) * (1.0 if drizzle > 0.5 else 0.0)
		spray.set_instance_transform(j, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * maxf(size, 0.0001)), at))
