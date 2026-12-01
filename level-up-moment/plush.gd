class_name Plush
extends Node3D
## One Godot Plush Character (Tibo, MIT). The clips give it its feet; PlushMotion adds the breathing, the blinking,
## the eyes, the head and the arms on top. Gardener extends this and adds what the gardener does with the turnips.

const SHADER := preload("res://plush.gdshader")
const ALBEDO := preload("res://plush/godot_plush_albedo.png")
const NORMAL := preload("res://plush/godot_plush_normal.png")

@onready var skeleton: Skeleton3D = $Model/Rig/Skeleton3D
@onready var mesh: MeshInstance3D = $Model/Rig/Skeleton3D/GodotPlushMesh
@onready var player: AnimationPlayer = $Model/AnimationPlayer

## The material that holds the colours, the eyes and the overalls.
var tint := ShaderMaterial.new()
var motion: PlushMotion
## A BoneAttachment3D on each hand bone: whatever the paw holds is a child of it, so it goes wherever the hand goes.
var paw_l: BoneAttachment3D
var paw_r: BoneAttachment3D


func _ready() -> void:
	_store_rest_positions()
	tint.shader = SHADER
	tint.set_shader_parameter(&"albedo_texture", ALBEDO)
	tint.set_shader_parameter(&"normal_texture", NORMAL)
	mesh.material_override = tint
	motion = PlushMotion.new()
	motion.material = tint
	skeleton.add_child(motion)
	# The skeleton keeps breathing and blinking while the rest of the scene is held.
	motion.process_mode = Node.PROCESS_MODE_ALWAYS
	paw_l = BoneAttachment3D.new()
	paw_r = BoneAttachment3D.new()
	paw_l.bone_name = &"DEF-hand.L"
	paw_r.bone_name = &"DEF-hand.R"
	skeleton.add_child(paw_l)
	skeleton.add_child(paw_r)
	player.get_animation(&"idle").loop_mode = Animation.LOOP_LINEAR
	stand()
	_dress()


## What this plush wears: the subclass fills it in.
func _dress() -> void:
	pass


## Keep each vertex's place in the rest pose in its colour, so the shader can paint the overalls on the body whatever
## the arms are doing. Colours hold 0 to 1: x from -1 to 1, y from 0 to 1.4, z from -0.5 to 0.5.
func _store_rest_positions() -> void:
	var source := mesh.mesh as ArrayMesh
	var tagged := ArrayMesh.new()
	for surface in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colours := PackedColorArray()
		colours.resize(vertices.size())
		for i in vertices.size():
			var v := vertices[i]
			colours[i] = Color(v.x * 0.5 + 0.5, v.y / 1.4, v.z + 0.5)
		arrays[Mesh.ARRAY_COLOR] = colours
		tagged.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	tagged.custom_aabb = source.get_aabb()
	mesh.mesh = tagged


## On its feet and still: the idle clip held at its first second.
func stand() -> void:
	player.play(&"idle")
	player.seek(0.0, true)
	player.pause()
