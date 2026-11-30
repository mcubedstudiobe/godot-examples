class_name Plush
extends Node3D
## One Godot Plush Character (Tibo, MIT): poses it, tints it and keeps it moving. The hero and
## every enemy is one of these; the factory tells each what to do through its PlushMotion.

const SHADER := preload("res://plush.gdshader")
const ALBEDO := preload("res://plush/godot_plush_albedo.png")
const NORMAL := preload("res://plush/godot_plush_normal.png")

## The base pose: this second of the idle animation, held.
@export var hold_at := 0.0
## What the plush does on top of the held pose.
@export var motion_mode := PlushMotion.Mode.HERO
## Colour wheel turn for the body (0 keeps the Godot blue).
@export var hue_shift := 0.0
@export var saturation := 1.0

@onready var mesh: MeshInstance3D = $Model/Rig/Skeleton3D/GodotPlushMesh
@onready var skeleton: Skeleton3D = $Model/Rig/Skeleton3D
@onready var player: AnimationPlayer = $Model/AnimationPlayer

## The tinted plush material. Its flash parameter washes the plush white for a hit, and its dead
## parameter turns the eyes into X's.
var tint := ShaderMaterial.new()
var motion := PlushMotion.new()


func _ready() -> void:
	tint.shader = SHADER
	tint.set_shader_parameter(&"albedo_texture", ALBEDO)
	tint.set_shader_parameter(&"normal_texture", NORMAL)
	tint.set_shader_parameter(&"hue_shift", hue_shift)
	tint.set_shader_parameter(&"saturation", saturation)
	mesh.material_override = tint
	motion.mode = motion_mode
	motion.material = tint
	skeleton.add_child(motion)
	stand()


## Back on its feet: restart the pose.
func stand() -> void:
	player.play(&"idle")
	player.seek(hold_at, true)
	player.pause()
	motion.calm()
	motion.active = true
	tint.set_shader_parameter(&"dead", 0.0)
	tint.set_shader_parameter(&"flash", 0.0)
