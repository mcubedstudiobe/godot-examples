class_name Drum
extends Node3D
## One drum wheel: a painted cylinder lying on its side, turned about the X axis. `set_angle` is the whole interface: the angle in
## radians says which face is at the front (a whole number of faces, a symbol square to the glass), and the speed sets how much
## the faces are smeared along the turn.

const SHADER := preload("res://drum.gdshader")
## Smear in radians for each radian a second of speed: about one frame's travel at 60 frames a second, shaved a little.
const BLUR_PER_SPEED := 0.0145
const BLUR_MAX := 0.28

var barrel := MeshInstance3D.new()
var material := ShaderMaterial.new()
var angle := 0.0


func build(radius: float, width: float) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = width
	cylinder.radial_segments = 96
	cylinder.rings = 1
	barrel.mesh = cylinder
	barrel.rotation.z = PI * 0.5
	material.shader = SHADER
	material.set_shader_parameter(&"radius", radius)
	material.set_shader_parameter(&"unit", radius * 0.4)
	material.set_shader_parameter(&"half_width", width * 0.5)
	barrel.material_override = material
	add_child(barrel)


func set_angle(value: float, speed: float) -> void:
	angle = value
	rotation.x = fposmod(value, TAU)
	material.set_shader_parameter(&"blur", minf(absf(speed) * BLUR_PER_SPEED, BLUR_MAX) if absf(speed) > 0.05 else 0.0)
