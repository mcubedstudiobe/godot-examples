class_name Plush
extends Node3D
## One Godot Plush Character (Tibo, MIT): poses it, tints it and keeps it moving. The hero is one
## of these; hero.gd tells its PlushMotion how to lean and where the sword is.

const SHADER := preload("res://plush.gdshader")
const ALBEDO := preload("res://plush/godot_plush_albedo.png")
const NORMAL := preload("res://plush/godot_plush_normal.png")

## The base pose: this second of the idle animation, held.
@export var hold_at := 0.0
## Colour wheel turn for the body (0 keeps the Godot blue).
@export var hue_shift := 0.0
@export var saturation := 1.0

@onready var mesh: MeshInstance3D = $Model/Rig/Skeleton3D/GodotPlushMesh
@onready var skeleton: Skeleton3D = $Model/Rig/Skeleton3D
@onready var player: AnimationPlayer = $Model/AnimationPlayer

## The tinted plush material. Its blink parameter closes the eyes.
var tint := ShaderMaterial.new()
var motion := PlushMotion.new()


func _ready() -> void:
	tint.shader = SHADER
	tint.set_shader_parameter(&"albedo_texture", ALBEDO)
	tint.set_shader_parameter(&"normal_texture", NORMAL)
	tint.set_shader_parameter(&"hue_shift", hue_shift)
	tint.set_shader_parameter(&"saturation", saturation)
	mesh.material_override = tint
	motion.material = tint
	skeleton.add_child(motion)
	player.play(&"idle")
	player.seek(hold_at, true)
	player.pause()
