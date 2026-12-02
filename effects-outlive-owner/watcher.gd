class_name Watcher
extends Plush
## The watcher: a plush in a thick striped scarf that stands with both paws pressed over its ears and flinches at every bang. It breathes and
## blinks, its eyes squeeze shut and its shoulders jump when a rocket goes off, and then it settles and looks up again. It never dances, and its
## face stays toward the camera.

const SCALE := 0.88
## Where each wrist goes to put the paw over the ear, in the plush's own space (+Y up, +Z in front, +X to its left), and which way the paw's
## own y axis points (from the wrist toward its centre).
const EAR_L := Vector3(0.47, 0.76, 0.24)
const EAR_R := Vector3(-0.47, 0.76, 0.24)
const PAW_REACH := 0.07
const EAR_AXIS_L := Vector3(-0.8, 0.5, -0.1)
const EAR_AXIS_R := Vector3(0.8, 0.5, -0.1)
## How fast the pose catches up with its goal (per second), and how long a flinch takes to fade (seconds).
const POSE_RATE := 12.0
const FLINCH_SECONDS := 0.55

## 1 at the instant of a bang, falling to 0.
var flinch := 0.0
var clock := 0.0


func _dress() -> void:
	scale = Vector3.ONE * SCALE
	tint.set_shader_parameter(&"outfit", 2)
	tint.set_shader_parameter(&"rim_colour", Vector3(0.7, 0.85, 1.0))
	motion.arm_stretch = 1.5
	reset_pose()


func reset_pose() -> void:
	flinch = 0.0
	clock = 0.0
	motion.reset()
	motion.arm_stretch = 1.5
	mouth_now = Vector3.ZERO
	update_mouth()
	_place_paws(0.0)


## A bang: the shoulders jump, the eyes squeeze shut and the mouth pulls tight.
func bang() -> void:
	flinch = 1.0


func step(delta: float) -> void:
	clock += delta
	flinch = maxf(flinch - delta / FLINCH_SECONDS, 0.0)
	var k := 1.0 - exp(-POSE_RATE * delta)
	var jolt := pow(flinch, 1.6)
	_place_paws(jolt)
	motion.shift = Vector3(0.0, -0.07 * jolt, -0.02 * jolt)
	motion.lean = lerpf(motion.lean, 10.0 * jolt, k * 2.0)
	motion.pitch = lerpf(motion.pitch, 6.0 * jolt - 3.0, k)
	motion.strain = lerpf(motion.strain, 0.18 + 0.55 * jolt, k)
	motion.wide = lerpf(motion.wide, 0.3 * (1.0 - jolt), k)
	motion.lid = lerpf(motion.lid, 0.12 + 0.88 * jolt, k * 2.0)
	var grimace := Vector3(0.1 + 0.2 * jolt, 0.014 + 0.05 * jolt, 1.0)
	mouth_now = mouth_now.lerp(grimace, 1.0 - exp(-16.0 * delta))
	update_mouth()


func _place_paws(jolt: float) -> void:
	var press := 1.0 + 0.1 * jolt
	motion.hand_l = EAR_L - EAR_AXIS_L.normalized() * PAW_REACH * press + Vector3(0.0, -0.03 * jolt, 0.0)
	motion.hand_r = EAR_R - EAR_AXIS_R.normalized() * PAW_REACH * press + Vector3(0.0, -0.03 * jolt, 0.0)
	motion.across_l = EAR_AXIS_L.normalized()
	motion.across_r = EAR_AXIS_R.normalized()
	motion.thumb_l = Vector3(0.0, 1.0, 0.3).normalized()
	motion.thumb_r = Vector3(0.0, 1.0, 0.3).normalized()
	motion.elbow_l = Vector3(0.8, -0.2, -0.5)
	motion.elbow_r = Vector3(-0.8, -0.2, -0.5)
