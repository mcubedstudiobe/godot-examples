class_name SpeedLines
extends CanvasLayer
## The speed lines: one full-screen ColorRect with one shader, on a CanvasLayer under the rest of the HUD. Every frame it asks the camera where the character is
## on the screen (`Camera3D.unproject_position()`) and sends that to the shader, with how strong the lines are. The lines themselves are all in
## speed_lines.gdshader.
##
## Steps, switched on one after another with the keys 1 to 5 (0 is none):
##   1  the rectangle: one ColorRect across the whole screen, under the HUD, as a flat wash
##   2  the angle round the character cut into thin lanes
##   3  each lane broken into dashes that slide outward, every lane with its own length, speed and offset
##   4  a fade toward the middle and a clear disc round the character
##   5  the lines' strength tied to the skater's speed: slow down and they vanish

## The speed at which the lines are at full strength, in metres a second.
const SPEED_FOR_FULL := 9.0
## The strongest the lines ever are: the most the intensity, which is their alpha, ever reaches.
const MAX_ALPHA := 0.7
## How quickly the strength follows the speed, per second (the bigger, the quicker).
const SMOOTHING := 6.0
## How fast the dashes slide outward, in dash lengths a second.
const DASH_RATE := 1.6
## Where the lines are centred, as a fraction of the character's height up from its feet.
const CENTRE_HEIGHT := 0.55
const SHADER := preload("res://speed_lines.gdshader")

var camera: Camera3D
var skater: Skater
var rect := ColorRect.new()
var material := ShaderMaterial.new()
## The lesson's own numbers, for the HUD and the logs.
var step_on := 0
var speed := 0.0
var target := 0.0
var intensity := 0.0
var phase := 0.0
## Whether every lane has its own dash length, speed and offset (the V key turns it off to show the dashes marching in step).
var per_lane := true:
	set(value):
		per_lane = value
		material.set_shader_parameter(&"per_lane", value)
var centre := Vector2.ZERO
var body_px := 0.0


func _ready() -> void:
	# Under the HUD: a layer below the HUD's.
	layer = 1
	# After Main has moved the camera this frame (it runs at priority 10), so the projection below and the rendered frame use the same camera.
	process_priority = 20
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = material
	material.shader = SHADER
	add_child(rect)
	reset()


func reset() -> void:
	phase = 0.0
	speed = skater.speed if skater != null else 0.0
	intensity = MAX_ALPHA
	set_step(step_on)


## Pick how much of the effect is on, 0 to 5.
func set_step(step: int) -> void:
	step_on = step
	rect.visible = step >= 1
	material.set_shader_parameter(&"lanes", step >= 2)
	material.set_shader_parameter(&"dashes", step >= 3)
	material.set_shader_parameter(&"masks", step >= 4)


func _process(delta: float) -> void:
	var size := get_viewport().get_visible_rect().size
	rect.size = size
	# Where the character is on the screen, and how tall it is there.
	var feet := skater.global_position
	var head := feet + Vector3.UP * Skater.HEIGHT
	var feet_px := camera.unproject_position(feet)
	var head_px := camera.unproject_position(head)
	body_px = feet_px.distance_to(head_px)
	centre = feet_px.lerp(head_px, CENTRE_HEIGHT)
	# The strength: smoothed toward speed / SPEED_FOR_FULL and capped at MAX_ALPHA, and only from the fifth step on; before it the lines sit at the cap whatever the speed is.
	speed = skater.speed
	target = minf(speed / SPEED_FOR_FULL, MAX_ALPHA) if step_on >= 5 else MAX_ALPHA
	intensity = lerpf(intensity, target, 1.0 - exp(-SMOOTHING * delta))
	phase += DASH_RATE * delta
	material.set_shader_parameter(&"centre", centre)
	material.set_shader_parameter(&"body_px", body_px)
	material.set_shader_parameter(&"canvas_size", size)
	material.set_shader_parameter(&"intensity", intensity)
	material.set_shader_parameter(&"phase", phase)
