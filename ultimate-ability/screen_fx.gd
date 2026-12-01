class_name ScreenFx
extends Control
## The release's two screen-wide effects, drawn under the interface so the damage number and the ability slot stay clean:
## the pulse (a warm light added over the whole picture) and the wave (a soft ring that grows from the caster until it has
## crossed every edge). Each is a ColorRect with its own shader; both are hidden while they are not in use.

const PULSE_SHADER := preload("res://pulse.gdshader")
const WAVE_SHADER := preload("res://wave.gdshader")

var pulse_rect := ColorRect.new()
var wave_rect := ColorRect.new()
var pulse_material := ShaderMaterial.new()
var wave_material := ShaderMaterial.new()
var pulse := 0.0
var wave_radius := 0.0
var wave_strength := 0.0
## The radius (in screen heights) at which the wave has passed the farthest corner, for the current centre and aspect.
var wave_final_radius := 1.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	wave_material.shader = WAVE_SHADER
	wave_rect.material = wave_material
	pulse_material.shader = PULSE_SHADER
	pulse_rect.material = pulse_material
	for rect: ColorRect in [wave_rect, pulse_rect]:
		rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.visible = false
		add_child(rect)
	reset()


func reset() -> void:
	pulse = 0.0
	wave_radius = 0.0
	wave_strength = 0.0
	_apply()


## Aim both effects at a point (a UV on the screen) and set how far the wave must travel to cross every edge.
func aim(centre_uv: Vector2, aspect: float, ring_width: float) -> void:
	pulse_material.set_shader_parameter(&"centre", centre_uv)
	pulse_material.set_shader_parameter(&"aspect", aspect)
	wave_material.set_shader_parameter(&"centre", centre_uv)
	wave_material.set_shader_parameter(&"aspect", aspect)
	wave_material.set_shader_parameter(&"width", ring_width)
	var far := 0.0
	for corner in [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(1.0, 1.0)]:
		far = maxf(far, ((corner as Vector2 - centre_uv) * Vector2(aspect, 1.0)).length())
	# The ring's bell curve reaches out about three widths either side of its radius.
	wave_final_radius = far + ring_width * 3.0


func set_pulse(value: float) -> void:
	pulse = value
	_apply()


func set_wave(radius: float, strength: float) -> void:
	wave_radius = radius
	wave_strength = strength
	_apply()


func _apply() -> void:
	pulse_material.set_shader_parameter(&"strength", pulse)
	wave_material.set_shader_parameter(&"radius", wave_radius)
	wave_material.set_shader_parameter(&"strength", wave_strength)
	pulse_rect.visible = pulse > 0.001
	wave_rect.visible = wave_strength > 0.001
