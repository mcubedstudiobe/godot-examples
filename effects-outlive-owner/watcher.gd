class_name Watcher
extends Plush
## The watcher: a plush in a thick striped scarf. It waits with its paws down, puts both paws over its ears as a fuse catches, flinches at the
## bang, and then, if the bang is still ringing out, lowers its paws and cheers with them up. If the bang was cut off, it just lowers them. It never
## dances, and its face stays toward the camera, tipped up at the sky.

const SCALE := 0.88
## Where each wrist goes to put the paw over the ear, in the plush's own space (+Y up, +Z in front, +X to its left), and which way the paw's
## own y axis points (from the wrist toward its centre).
const EAR_L := Vector3(0.47, 0.76, 0.24)
const EAR_R := Vector3(-0.47, 0.76, 0.24)
const PAW_REACH := 0.07
const EAR_AXIS_L := Vector3(-0.8, 0.5, -0.1)
const EAR_AXIS_R := Vector3(0.8, 0.5, -0.1)
## Paws at rest, down by its sides, and thrown up in a cheer.
const REST_L := Vector3(0.5, 0.2, 0.06)
const REST_R := Vector3(-0.5, 0.2, 0.06)
const CHEER_L := Vector3(0.62, 1.1, 0.12)
const CHEER_R := Vector3(-0.62, 1.1, 0.12)
## How far its face tips up at the sky, in degrees.
const LOOK_UP := -32.0
## How fast the pose catches up with its goal (per second), and how long a flinch takes to fade (seconds).
const POSE_RATE := 12.0
const FLINCH_SECONDS := 0.55

## 1 at the instant of a bang, falling to 0.
var flinch := 0.0
## 0 is the paws down, 1 over its ears. It is braced from a rocket's lift-off until the flinch has passed.
var braced := 0.0
var braced_goal := 0.0
## 0 to 1: the cheer, with the paws up and a wide grin. It is on while a bang is still ringing out.
var cheer := 0.0
var cheer_goal := 0.0
var heard_bang := false
## How many rockets are lit and have not gone off yet.
var lit := 0
var clock := 0.0


func _dress() -> void:
	scale = Vector3.ONE * SCALE
	tint.set_shader_parameter(&"outfit", 2)
	tint.set_shader_parameter(&"rim_colour", Vector3(0.7, 0.85, 1.0))
	motion.arm_stretch = 1.5
	reset_pose()


func reset_pose() -> void:
	flinch = 0.0
	braced = 0.0
	braced_goal = 0.0
	cheer = 0.0
	cheer_goal = 0.0
	heard_bang = false
	lit = 0
	clock = 0.0
	motion.reset()
	motion.arm_stretch = 1.5
	mouth_now = Vector3.ZERO
	update_mouth()
	_place_paws(0.0)


## A fuse catches: the paws go up over the ears before the bang. They stay there until the last lit rocket has gone off.
func brace() -> void:
	lit += 1
	braced_goal = 1.0


## A bang: the shoulders jump, the eyes squeeze shut and the mouth pulls tight.
func bang() -> void:
	lit = maxi(lit - 1, 0)
	flinch = 1.0
	heard_bang = true


## Tell it whether a bang is still sounding.
func hear(ringing: bool) -> void:
	cheer_goal = 1.0 if ringing and heard_bang and lit == 0 and flinch < 0.3 else 0.0


func step(delta: float) -> void:
	clock += delta
	flinch = maxf(flinch - delta / FLINCH_SECONDS, 0.0)
	if heard_bang and flinch <= 0.0 and lit == 0:
		braced_goal = 0.0
	var k := 1.0 - exp(-POSE_RATE * delta)
	braced = lerpf(braced, braced_goal, k)
	cheer = lerpf(cheer, cheer_goal, 1.0 - exp(-6.0 * delta))
	if cheer_goal <= 0.0 and cheer < 0.05 and flinch <= 0.0:
		heard_bang = false
	var jolt := pow(flinch, 1.6)
	_place_paws(jolt)
	motion.shift = Vector3(0.0, -0.07 * jolt, -0.02 * jolt)
	motion.lean = lerpf(motion.lean, 10.0 * jolt, k * 2.0)
	motion.pitch = lerpf(motion.pitch, LOOK_UP + 22.0 * jolt - 8.0 * cheer, k)
	motion.strain = lerpf(motion.strain, 0.55 * jolt * braced, k)
	motion.wide = lerpf(motion.wide, 0.3 * (1.0 - jolt) + 0.5 * cheer, k)
	motion.lid = lerpf(motion.lid, 0.12 * braced + 0.88 * jolt, k * 2.0)
	var grimace := Vector3(0.1 + 0.2 * jolt, 0.014 + 0.05 * jolt, 1.0)
	var grin := Vector3(0.3, 0.12, 1.0)
	mouth_now = mouth_now.lerp(grimace.lerp(grin, cheer), 1.0 - exp(-16.0 * delta))
	update_mouth()


func _place_paws(jolt: float) -> void:
	var press := 1.0 + 0.1 * jolt
	var ear_l := EAR_L - EAR_AXIS_L.normalized() * PAW_REACH * press + Vector3(0.0, -0.03 * jolt, 0.0)
	var ear_r := EAR_R - EAR_AXIS_R.normalized() * PAW_REACH * press + Vector3(0.0, -0.03 * jolt, 0.0)
	motion.hand_l = REST_L.lerp(ear_l, braced).lerp(CHEER_L, cheer)
	motion.hand_r = REST_R.lerp(ear_r, braced).lerp(CHEER_R, cheer)
	var at_ears := braced * (1.0 - cheer)
	motion.across_l = EAR_AXIS_L.normalized() * at_ears if at_ears > 0.02 else Vector3.ZERO
	motion.across_r = EAR_AXIS_R.normalized() * at_ears if at_ears > 0.02 else Vector3.ZERO
	motion.thumb_l = Vector3(0.0, 1.0, 0.3).normalized() if at_ears > 0.02 else Vector3.UP
	motion.thumb_r = Vector3(0.0, 1.0, 0.3).normalized() if at_ears > 0.02 else Vector3.UP
	motion.elbow_l = Vector3(0.7, -1.0, -0.2).lerp(Vector3(0.8, -0.2, -0.5), braced).lerp(Vector3(0.9, 0.1, -0.2), cheer)
	motion.elbow_r = Vector3(-0.7, -1.0, -0.2).lerp(Vector3(-0.8, -0.2, -0.5), braced).lerp(Vector3(-0.9, 0.1, -0.2), cheer)
