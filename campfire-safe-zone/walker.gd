class_name Walker
extends Plush
## The cold one, out in the fog: its arms are hugged round itself, it shivers, its teeth chatter and there is frost on its hat. As it comes into
## the firelight it relaxes (the shoulders drop, the arms open, the shivering stops) and, when it sits down on the log, it holds its paws out
## to the fire like its friend. The Traveller body moves it; this node only decides how the plush carries itself.

const SCALE := 0.82
const SIT_LIFT := -0.3
## Paws, in the plush's own space (+Y up, +Z in front, +X to its left): hugged across the chest, hanging at its sides, held out to a fire.
const HUG_L := Vector3(-0.1, 0.47, 0.46)
const HUG_R := Vector3(0.1, 0.43, 0.48)
const SIDE_L := Vector3(0.42, 0.4, 0.14)
const SIDE_R := Vector3(-0.42, 0.4, 0.14)
const OUT_L := Vector3(0.3, 0.5, 0.64)
const OUT_R := Vector3(-0.3, 0.5, 0.64)
## How long it takes to stop shivering once it is warm, and how often its teeth chatter.
const RELAX_SECONDS := 2.2
const CHATTER_HZ := 8.0
const SHIVER := 0.8
const WALK_SPEED := 1.05

var sit := SitModifier.new()
var hat := ShaderMaterial.new()
## 1 when it is freezing, 0 when it is warm. It falls while the plush is in the light and rises again if it walks back out.
var cold := 1.0
## 0 standing, 1 sitting.
var seated := 0.0
var clock := 0.0


func _dress() -> void:
	scale = Vector3.ONE * SCALE
	tint.set_shader_parameter(&"rim_colour", Vector3(0.7, 0.85, 1.0))
	tint.set_shader_parameter(&"glow_scale", 0.25)
	tint.set_shader_parameter(&"rim_strength", 0.35)
	motion.arm_stretch = 1.6
	player.get_animation(&"walk").loop_mode = Animation.LOOP_LINEAR
	skeleton.add_child(sit)
	sit.process_mode = Node.PROCESS_MODE_ALWAYS
	_make_hat()
	reset_pose()


func reset_pose() -> void:
	cold = 1.0
	seated = 0.0
	clock = 0.0
	sit.weight = 0.0
	motion.reset()
	motion.arm_stretch = 1.6
	motion.hand_l = HUG_L
	motion.hand_r = HUG_R
	motion.elbow_l = Vector3(0.7, -0.8, 0.3)
	motion.elbow_r = Vector3(-0.7, -0.8, 0.3)
	player.play(&"idle")


## A knitted hat with a bobble and a striped cuff, riding on the head bone. Its frost melts as the plush warms.
func _make_hat() -> void:
	var hat_node := Node3D.new()
	hat.shader = load("res://knit.gdshader")
	hat.set_shader_parameter(&"wool", Color(0.1, 0.5, 0.58))
	hat.set_shader_parameter(&"stripes", 0.0)
	var cuff_material := ShaderMaterial.new()
	cuff_material.shader = load("res://knit.gdshader")
	cuff_material.set_shader_parameter(&"wool", Color(0.88, 0.92, 1.0))
	var profile := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.38, 0.0), Vector2(0.395, 0.05), Vector2(0.375, 0.16), Vector2(0.32, 0.27), Vector2(0.24, 0.36),
		Vector2(0.13, 0.42), Vector2(0.0, 0.44),
	])
	var crown := MeshInstance3D.new()
	crown.mesh = Lathe.mesh(profile, 36, true)
	crown.material_override = hat
	hat_node.add_child(crown)
	var cuff := MeshInstance3D.new()
	var ring := CylinderMesh.new()
	ring.top_radius = 0.4
	ring.bottom_radius = 0.405
	ring.height = 0.11
	ring.radial_segments = 36
	ring.rings = 1
	cuff.mesh = ring
	cuff.material_override = cuff_material
	cuff.position = Vector3(0.0, 0.045, 0.0)
	hat_node.add_child(cuff)
	var bobble := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.085
	sphere.height = 0.17
	bobble.mesh = sphere
	bobble.material_override = cuff_material
	bobble.position = Vector3(0.0, 0.48, 0.0)
	hat_node.add_child(bobble)
	add_child(hat_node)
	hat_node.position = Vector3(0.0, 1.06, -0.03)
	hat_node.rotation_degrees = Vector3(-8.0, 0.0, 6.0)
	motion.follow(&"DEF-head", hat_node)


## One step. `warm` is true while the plush stands in the firelight (the lesson's Area3D says so), `moving` how fast it walks, 0 to 1.
func step(delta: float, warm: bool, moving: float) -> void:
	clock += delta
	cold = move_toward(cold, 0.0 if warm else 1.0, delta / RELAX_SECONDS)
	var k := 1.0 - exp(-8.0 * delta)
	var openness := seated
	# Arms: hugged when cold, hanging when warm, held out to the fire once it sits.
	var rest_l := SIDE_L.lerp(HUG_L, cold).lerp(OUT_L, openness)
	var rest_r := SIDE_R.lerp(HUG_R, cold).lerp(OUT_R, openness)
	var lower := Vector3(0.0, SIT_LIFT * seated, 0.0)
	motion.hand_l = motion.hand_l.lerp(rest_l + lower, k)
	motion.hand_r = motion.hand_r.lerp(rest_r + lower, k)
	motion.elbow_l = motion.elbow_l.lerp(Vector3(0.7, -0.8, 0.3).lerp(Vector3(0.6, -1.0, 0.1), 1.0 - cold), k)
	motion.elbow_r = motion.elbow_r.lerp(Vector3(-0.7, -0.8, 0.3).lerp(Vector3(-0.6, -1.0, 0.1), 1.0 - cold), k)
	# The shiver: the body rocks and the paws tremble (PlushMotion's strain), the shoulders are up and the head is tucked in.
	motion.strain = cold * SHIVER
	motion.lean = lerpf(motion.lean, 9.0 * cold * (1.0 - seated), k)
	motion.pitch = lerpf(motion.pitch, -7.0 * cold, k)
	motion.tilt = lerpf(motion.tilt, 5.0 * cold * sin(clock * 2.1), k)
	motion.lid = lerpf(motion.lid, 0.4 * cold + 0.14 * (1.0 - cold) * seated, k)
	motion.shift = Vector3(0.0, SIT_LIFT * seated + 0.02 * cold, 0.0)
	sit.weight = seated
	# Teeth chatter while cold: a small mouth that opens and snaps shut. Warm, it rests in a soft smile.
	var chatter := maxf(0.0, sin(clock * TAU * CHATTER_HZ)) * cold
	mouth_now = mouth_now.lerp(Vector3(0.13 + 0.02 * (1.0 - cold), 0.018 + 0.045 * chatter, 1.0 if chatter > 0.2 else 0.0), 1.0 - exp(-30.0 * delta))
	update_mouth()
	hat.set_shader_parameter(&"frost", 0.12 + 0.88 * cold)
	var want := &"walk" if moving > 0.05 and seated < 0.01 else &"idle"
	if seated > 0.01:
		want = &"idle"
	if player.current_animation != want or not player.is_playing():
		player.play(want, 0.18)
	player.speed_scale = maxf(moving * 1.0, 0.0) if want == &"walk" else 1.0
