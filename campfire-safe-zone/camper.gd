class_name Camper
extends Plush
## The warm one: already on the log, in a camp shirt, with both paws held out to the fire. It is content. It breathes slowly, blinks, rubs its
## paws a little, and when the traveller steps into the light it turns its head to look and gives a small nod. It never dances.

const SCALE := 0.82
## How far the body drops when it sits on the log (the plush's own space).
const SIT_LIFT := -0.3
## Where each paw is held, in the plush's own space (+Y up, +Z in front, +X to its left): out in front, towards the fire.
const PAWS_L := Vector3(0.3, 0.5, 0.64)
const PAWS_R := Vector3(-0.3, 0.5, 0.64)
const RUB_HZ := 0.7
const RUB_METRES := 0.03
## The head's yaw towards the traveller at most, in degrees, and how fast it turns.
const GLANCE_DEGREES := 38.0
const GLANCE_RATE := 3.5

var sit := SitModifier.new()
var clock := 0.0
## 0 to 1: how much the traveller has come into the light, so the glance and the nod ease in.
var attention := 0.0


func _dress() -> void:
	scale = Vector3.ONE * SCALE
	tint.set_shader_parameter(&"outfit", 1)
	tint.set_shader_parameter(&"rim_colour", Vector3(1.0, 0.7, 0.4))
	tint.set_shader_parameter(&"glow_scale", 0.25)
	tint.set_shader_parameter(&"rim_strength", 0.35)
	motion.arm_stretch = 1.6
	motion.elbow_l = Vector3(0.6, -1.0, 0.1)
	motion.elbow_r = Vector3(-0.6, -1.0, 0.1)
	skeleton.add_child(sit)
	sit.process_mode = Node.PROCESS_MODE_ALWAYS
	reset_pose()


func reset_pose() -> void:
	clock = 0.0
	attention = 0.0
	motion.reset()
	motion.arm_stretch = 1.6
	motion.shift = Vector3(0.0, SIT_LIFT, 0.0)
	motion.hand_l = PAWS_L + Vector3(0.0, SIT_LIFT, 0.0)
	motion.hand_r = PAWS_R + Vector3(0.0, SIT_LIFT, 0.0)
	mouth_now = Vector3(0.14, 0.016, 1.0)
	update_mouth()


## One step of the camper's day. `visitor` is the traveller's place in the plush's own space (x to its left, z in front) and `near` how
## close the traveller is, from 0 (out in the fog) to 1 (in the light).
func step(delta: float, visitor: Vector3, near: float) -> void:
	clock += delta
	attention = move_toward(attention, near, delta * 0.8)
	var k := 1.0 - exp(-8.0 * delta)
	var rub := Vector3(sin(clock * TAU * RUB_HZ) * RUB_METRES, sin(clock * TAU * RUB_HZ * 2.0) * RUB_METRES * 0.4, 0.0)
	var lower := Vector3(0.0, SIT_LIFT, 0.0)
	motion.hand_l = motion.hand_l.lerp(PAWS_L + lower - rub, k)
	motion.hand_r = motion.hand_r.lerp(PAWS_R + lower + rub, k)
	# A glance at the visitor: the head turns towards it, never further than GLANCE_DEGREES, and the plush nods once as it comes near.
	var want := clampf(rad_to_deg(atan2(visitor.x, maxf(visitor.z, 0.2))), -GLANCE_DEGREES, GLANCE_DEGREES) * attention
	motion.look_yaw = lerpf(motion.look_yaw, -want, 1.0 - exp(-GLANCE_RATE * delta))
	motion.pitch = lerpf(motion.pitch, 2.0 - 5.0 * sin(clamp(attention, 0.0, 1.0) * PI) * 0.6, k)
	motion.tilt = lerpf(motion.tilt, 3.0 * sin(clock * 0.5), k)
	motion.lid = lerpf(motion.lid, 0.3 - 0.12 * attention, k)
	mouth_now = mouth_now.lerp(Vector3(0.14 + 0.03 * attention, 0.016 + 0.014 * attention, 1.0), k)
	update_mouth()
