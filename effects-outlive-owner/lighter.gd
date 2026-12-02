class_name Lighter
extends Plush
## The celebrant: a plush in a party hat and a plum waistcoat, holding a lit sparkler in its right paw. It touches the sparkler to a rocket's
## fuse, steps back to watch the rocket go, and shuffles along to the next bottle. It breathes and blinks, grins, and never dances. Its face
## stays toward the camera through every move.
##
## Poses are written in the plush's own space: +Y up, +Z in front of it, +X to its left, in metres. The sparkler is described by where the paw
## grips it (`grip`) and which way it points (`shaft`), the way the miner's pick is in block-mining-progress.

const SCALE := 0.9
## How far its face tips up at the sky, in degrees.
const LOOK_UP := -30.0
## How far a paw's centre is past its wrist, and how long the sparkler is from the grip to its lit tip.
const PAW_REACH := 0.07
const SPARKLER_LENGTH := 0.5
## Held at rest: up by the right shoulder, pointing up and a little toward the camera. Held out to a fuse: pointing out to its right and down.
const HOLD_GRIP := Vector3(-0.44, 0.5, 0.36)
const HOLD_SHAFT := Vector3(-0.12, 0.92, 0.3)
const TOUCH_SHAFT := Vector3(-0.8, -0.3, 0.1)
## How fast the pose catches up with its goal (per second), and how long a step along the row takes.
const POSE_RATE := 10.0
const SHUFFLE_SECONDS := 0.4
const SPARK_AMOUNT := 40

## 0 is the sparkler held up, 1 is its tip on the fuse.
var reach := 0.0
var reach_goal := 0.0
## Where the fuse is, in the plush's own space, while it is lighting one.
var fuse_world := Vector3.ZERO
var fuse_local := Vector3.ZERO
## 0 to 1: how pleased it is (a bigger grin and wider eyes), after a rocket goes up.
var cheer := 0.0
var cheer_goal := 0.0
var clock := 0.0
var hop := 0.0
var sparkler: Node3D
var tip: Marker3D
var tip_light := OmniLight3D.new()
var tip_glow := MeshInstance3D.new()
var sparks: GPUParticles3D
var grip_now := HOLD_GRIP
var shaft_now := HOLD_SHAFT.normalized()
var bar_now := Vector3(0.0, 0.0, -1.0)
var tween: Tween


func _dress() -> void:
	scale = Vector3.ONE * SCALE
	tint.set_shader_parameter(&"outfit", 1)
	tint.set_shader_parameter(&"rim_colour", Vector3(1.0, 0.75, 0.55))
	tint.set_shader_parameter(&"rim_strength", 0.45)
	motion.thumb_l = Vector3.UP
	motion.thumb_r = Vector3.UP
	motion.elbow_l = Vector3(0.6, -1.0, -0.2)
	motion.elbow_r = Vector3(-0.6, -1.0, -0.3)
	motion.arm_stretch = 1.5
	_make_sparkler()
	_make_hat()
	reset_pose()


func reset_pose() -> void:
	if tween != null:
		tween.kill()
	reach = 0.0
	reach_goal = 0.0
	cheer = 0.0
	cheer_goal = 0.0
	hop = 0.0
	clock = 0.0
	motion.reset()
	motion.arm_stretch = 1.5
	mouth_now = Vector3.ZERO
	update_mouth()
	_place_sparkler()


## Take one step along the row to a new place on the deck, with a little hop in it.
func shuffle_to(x: float) -> void:
	if tween != null:
		tween.kill()
	tween = create_tween()
	tween.tween_property(self, "position:x", x, SHUFFLE_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(self, "hop", 1.0, SHUFFLE_SECONDS * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "hop", 0.0, SHUFFLE_SECONDS * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


## Reach out and touch the sparkler to a fuse at this world position.
func touch(fuse_at: Vector3) -> void:
	fuse_world = fuse_at
	reach_goal = 1.0
	cheer_goal = 0.0


## Draw the sparkler back and watch.
func release() -> void:
	reach_goal = 0.0
	cheer_goal = 1.0


func step(delta: float) -> void:
	clock += delta
	var k := 1.0 - exp(-POSE_RATE * delta)
	reach = lerpf(reach, reach_goal, k)
	fuse_local = to_local(fuse_world)
	cheer = lerpf(cheer, cheer_goal, 1.0 - exp(-4.0 * delta))
	_place_sparkler()
	var forward := sin(hop * PI)
	motion.shift = Vector3(0.0, 0.05 * forward, 0.0)
	motion.lean = lerpf(motion.lean, 7.0 * reach - 2.0 * cheer, k)
	motion.pitch = lerpf(motion.pitch, LOOK_UP - 5.0 * cheer, k)
	motion.tilt = lerpf(motion.tilt, 2.5 * reach, k)
	motion.wide = lerpf(motion.wide, 0.25 + 0.35 * cheer, k)
	# The other paw rests at its side, swaying a little with the breath.
	motion.hand_l = motion.hand_l.lerp(Vector3(0.5, 0.2, 0.06) + Vector3(0.0, 0.015 * sin(clock * 1.6), 0.0), k)
	motion.elbow_l = Vector3(0.7, -1.0, -0.2)
	var grin := Vector3(0.13 + 0.05 * cheer, 0.035 + 0.03 * cheer, 1.0)
	mouth_now = mouth_now.lerp(grin, 1.0 - exp(-12.0 * delta))
	update_mouth()
	# The tip glows brighter while it is on a fuse.
	tip_light.light_energy = 0.5 + 0.5 * reach
	tip_glow.scale = Vector3.ONE * (0.2 + 0.1 * reach)


## Put the paw where the sparkler's pose says, with the sparkler's axis along the paw's own x and its bar along the paw's y.
func _place_sparkler() -> void:
	var held_shaft := HOLD_SHAFT.normalized()
	var held_bar := held_shaft.cross(Vector3.RIGHT).normalized()
	var touch_shaft := TOUCH_SHAFT.normalized()
	var touch_bar := touch_shaft.cross(Vector3.RIGHT).normalized()
	var touch_grip := fuse_local - touch_shaft * SPARKLER_LENGTH
	grip_now = HOLD_GRIP.lerp(touch_grip, reach)
	shaft_now = held_shaft.slerp(touch_shaft, reach).normalized()
	bar_now = held_bar.slerp(touch_bar, reach).normalized()
	motion.hand_r = grip_now - bar_now * PAW_REACH
	motion.thumb_r = shaft_now
	motion.across_r = bar_now
	motion.elbow_r = Vector3(-0.7, -1.0, -0.4)


func _make_sparkler() -> void:
	sparkler = Node3D.new()
	sparkler.name = "Sparkler"
	paw_r.add_child(sparkler)
	sparkler.transform = Transform3D(Basis(Vector3(0.0, 1.0, 0.0), Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0)), Vector3(0.0, PAW_REACH, 0.0))
	var wire := StandardMaterial3D.new()
	wire.albedo_color = Color("#b8bcc8")
	wire.metallic = 0.9
	wire.roughness = 0.35
	var coat := StandardMaterial3D.new()
	coat.albedo_color = Color("#30323a")
	coat.roughness = 0.8
	var rod := CylinderMesh.new()
	rod.top_radius = 0.008
	rod.bottom_radius = 0.008
	rod.height = SPARKLER_LENGTH + 0.1
	rod.radial_segments = 8
	rod.rings = 1
	var rod_node := MeshInstance3D.new()
	rod_node.mesh = rod
	rod_node.material_override = wire
	rod_node.position = Vector3(0.0, (SPARKLER_LENGTH - 0.1) * 0.5, 0.0)
	sparkler.add_child(rod_node)
	var powder := CylinderMesh.new()
	powder.top_radius = 0.016
	powder.bottom_radius = 0.016
	powder.height = 0.3
	powder.radial_segments = 8
	powder.rings = 1
	var powder_node := MeshInstance3D.new()
	powder_node.mesh = powder
	powder_node.material_override = coat
	powder_node.position = Vector3(0.0, SPARKLER_LENGTH - 0.15, 0.0)
	sparkler.add_child(powder_node)
	tip = Marker3D.new()
	tip.name = "Tip"
	tip.position = Vector3(0.0, SPARKLER_LENGTH, 0.0)
	sparkler.add_child(tip)
	# The lit end: a soft glow, a warm light, and a fizz of tiny sparks that fall behind it.
	var glow_mesh := QuadMesh.new()
	glow_mesh.size = Vector2(1.0, 1.0)
	glow_mesh.material = Effects.spark_material()
	glow_mesh.material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow_mesh.material.vertex_color_use_as_albedo = false
	glow_mesh.material.albedo_color = Color(2.4, 1.9, 1.1)
	tip_glow.mesh = glow_mesh
	tip_glow.scale = Vector3.ONE * 0.2
	tip_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tip.add_child(tip_glow)
	tip_light.light_color = Color("#ffcf8a")
	tip_light.light_energy = 0.5
	tip_light.omni_range = 1.0
	tip_light.shadow_enabled = false
	tip.add_child(tip_light)
	var material := ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	material.emission_sphere_radius = 0.012
	material.direction = Vector3.UP
	material.spread = 180.0
	material.initial_velocity_min = 0.3
	material.initial_velocity_max = 1.3
	material.gravity = Vector3(0.0, -2.0, 0.0)
	material.damping_min = 0.6
	material.damping_max = 1.2
	material.scale_min = 0.5
	material.scale_max = 1.0
	material.scale_curve = Effects._curve([Vector2(0.0, 1.0), Vector2(1.0, 0.0)])
	material.color_ramp = Effects._ramp([Color(3.0, 2.6, 1.6), Color(1.8, 1.1, 0.35), Color(0.6, 0.2, 0.05)], [0.0, 0.5, 1.0])
	var dot := QuadMesh.new()
	dot.size = Vector2(0.075, 0.075)
	dot.material = Effects.spark_material()
	sparks = GPUParticles3D.new()
	sparks.name = "SparklerSparks"
	sparks.amount = SPARK_AMOUNT
	sparks.lifetime = 0.45
	sparks.local_coords = false
	sparks.fixed_fps = 60
	sparks.use_fixed_seed = true
	sparks.seed = 77
	sparks.visibility_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
	sparks.process_material = material
	sparks.draw_pass_1 = dot
	tip.add_child(sparks)


## The party hat: a striped cone with a gold band and a pom-pom, tipped a little, riding on the head bone.
func _make_hat() -> void:
	var hat := Node3D.new()
	var profile := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.27, 0.0), Vector2(0.255, 0.05), Vector2(0.15, 0.3), Vector2(0.06, 0.5), Vector2(0.0, 0.54)])
	var cone := MeshInstance3D.new()
	cone.mesh = Lathe.mesh(profile, 36, true)
	var shader := ShaderMaterial.new()
	shader.shader = load("res://party_hat.gdshader")
	cone.material_override = shader
	hat.add_child(cone)
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("#f2b53a")
	gold.metallic = 0.6
	gold.roughness = 0.3
	var band := CylinderMesh.new()
	band.top_radius = 0.274
	band.bottom_radius = 0.28
	band.height = 0.05
	band.radial_segments = 36
	band.rings = 1
	var band_node := MeshInstance3D.new()
	band_node.mesh = band
	band_node.material_override = gold
	band_node.position = Vector3(0.0, 0.025, 0.0)
	hat.add_child(band_node)
	var pom := SphereMesh.new()
	pom.radius = 0.06
	pom.height = 0.12
	pom.radial_segments = 16
	pom.rings = 8
	var pom_node := MeshInstance3D.new()
	pom_node.mesh = pom
	pom_node.material_override = gold
	pom_node.position = Vector3(0.0, 0.55, 0.0)
	hat.add_child(pom_node)
	for part: Node in hat.get_children():
		if part is GeometryInstance3D:
			(part as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(hat)
	hat.position = Vector3(0.0, 1.07, -0.03)
	hat.rotation_degrees = Vector3(-7.0, 0.0, -10.0)
	motion.follow(&"DEF-head", hat)
