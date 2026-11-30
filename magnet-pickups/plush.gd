class_name Plush
extends Node3D
## One Godot Plush Character (Tibo, MIT). It runs on its own `run` clip. PlushMotion adds the
## breathing, the blinking, a forward lean and the eyes on top of it.

const SHADER := preload("res://plush.gdshader")
const ALBEDO := preload("res://plush/godot_plush_albedo.png")
const NORMAL := preload("res://plush/godot_plush_normal.png")
## The run clip is one stride cycle; this is the ground speed it matches at normal playback.
const CLIP_SPEED := 2.2

@onready var skeleton: Skeleton3D = $Model/Rig/Skeleton3D
@onready var mesh: MeshInstance3D = $Model/Rig/Skeleton3D/GodotPlushMesh
@onready var player: AnimationPlayer = $Model/AnimationPlayer

## The material that holds the colours and the eyes.
var tint := ShaderMaterial.new()
var motion := PlushMotion.new()


func _ready() -> void:
	tint.shader = SHADER
	tint.set_shader_parameter(&"albedo_texture", ALBEDO)
	tint.set_shader_parameter(&"normal_texture", NORMAL)
	mesh.material_override = tint
	motion.material = tint
	skeleton.add_child(motion)
	player.get_animation(&"run").loop_mode = Animation.LOOP_LINEAR
	player.get_animation(&"idle").loop_mode = Animation.LOOP_LINEAR
	player.play(&"run")


## Run at this ground speed: the clip plays faster or slower so the feet keep up.
func run_at(speed: float) -> void:
	player.speed_scale = speed / CLIP_SPEED
