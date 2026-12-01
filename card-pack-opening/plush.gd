class_name Plush
extends Node3D
## One Godot Plush Character (Tibo, MIT). The clip gives it its feet; PlushMotion adds the breathing, the blinking,
## the eyes, the head and the sitting on top. Watcher extends this and adds what the plush does at the card table.

const SHADER := preload("res://plush.gdshader")
const ALBEDO := preload("res://plush/godot_plush_albedo.png")
const NORMAL := preload("res://plush/godot_plush_normal.png")

@onready var skeleton: Skeleton3D = $Model/Rig/Skeleton3D
@onready var mesh: MeshInstance3D = $Model/Rig/Skeleton3D/GodotPlushMesh
@onready var player: AnimationPlayer = $Model/AnimationPlayer

var tint := ShaderMaterial.new()
var motion: PlushMotion


func _ready() -> void:
	tint.shader = SHADER
	tint.set_shader_parameter(&"albedo_texture", ALBEDO)
	tint.set_shader_parameter(&"normal_texture", NORMAL)
	mesh.material_override = tint
	motion = PlushMotion.new()
	motion.material = tint
	skeleton.add_child(motion)
	motion.process_mode = Node.PROCESS_MODE_ALWAYS
	player.get_animation(&"idle").loop_mode = Animation.LOOP_LINEAR
	player.play(&"idle")
	player.seek(0.0, true)
	player.pause()
