class_name PlushMotion
extends SkeletonModifier3D
## Keeps a plush alive on top of its run clip: it breathes and blinks all the time, leans
## forward, and opens its eyes wide, and the Runner sets how much. A SkeletonModifier3D only adds
## to the pose for this frame, so nothing drifts.

const BEAT := 112.0 ## breaths' tempo, beats per minute

## The plush's shader material, for blinking and the eyes.
var material: ShaderMaterial
var time := 0.0
var next_blink := 1.9
var blink := 0.0

## Degrees the body leans forward, and how far the eyes are open wide and gold (0 to 1).
var lean := 0.0
var wide := 0.0
var greed := 0.0
## A sideways tilt in degrees, for leaning into a turn.
var bank := 0.0


func _process_modification_with_delta(delta: float) -> void:
	time += delta
	var skeleton := get_skeleton()
	var breath := sin(time * BEAT / 60.0 * TAU * 0.25)
	var i := skeleton.find_bone(&"DEF-head")
	var turn := Quaternion.from_euler(Vector3(lean + breath * 1.2, 0.0, bank) * PI / 180.0)
	skeleton.set_bone_pose_rotation(i, skeleton.get_bone_pose_rotation(i) * turn)
	next_blink -= delta
	if next_blink <= 0.0:
		blink = 1.0
		next_blink = 2.2 + fmod(time * 7.31, 1.6)
	blink = move_toward(blink, 0.0, delta * 7.0)
	if material != null:
		material.set_shader_parameter(&"blink", blink)
		material.set_shader_parameter(&"wide", wide)
		material.set_shader_parameter(&"greed", greed)
