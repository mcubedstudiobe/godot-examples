class_name Sparks
extends GPUParticles3D
## A one-shot burst of glowing specks. The colour, the count and the seed are set by the caller, and the particle
## system uses a fixed seed and a fixed rate, so a burst looks the same every run.

const DOT := preload("res://soft_dot.tres")

var process := ParticleProcessMaterial.new()
var draw := StandardMaterial3D.new()


func _init() -> void:
	one_shot = true
	emitting = false
	explosiveness = 1.0
	lifetime = 1.1
	amount = 96
	use_fixed_seed = true
	fixed_fps = 60
	interpolate = false
	local_coords = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	process.direction = Vector3(0.0, 1.0, 0.35)
	process.spread = 75.0
	process.initial_velocity_min = 0.5
	process.initial_velocity_max = 1.5
	process.gravity = Vector3(0.0, -1.1, 0.0)
	process.damping_min = 0.6
	process.damping_max = 1.4
	process.scale_min = 0.5
	process.scale_max = 1.3
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 0.0))
	shrink.add_point(Vector2(0.12, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	var curve := CurveTexture.new()
	curve.curve = shrink
	process.scale_curve = curve
	process_material = process
	draw.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	draw.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	draw.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	draw.vertex_color_use_as_albedo = true
	draw.albedo_texture = DOT
	draw.no_depth_test = false
	draw.disable_fog = true
	var quad := QuadMesh.new()
	quad.size = Vector2(0.05, 0.05)
	quad.material = draw
	draw_pass_1 = quad


## Throw `count` specks of `colour` (values above 1 glow) from here.
func burst(colour: Color, count: int, seed_value: int) -> void:
	seed = seed_value
	process.color = colour
	amount_ratio = clampf(float(count) / float(amount), 0.0, 1.0)
	restart()
	emitting = true
