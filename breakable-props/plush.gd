class_name Plush
extends Node3D
## One Godot Plush Character (Tibo, MIT). The clips give it its feet; PlushMotion adds the breathing,
## the blinking, the eyes, the head and the bat swing on top. It wears overalls (painted by the shader),
## safety goggles on its head and holds a bat in its right hand.

const SHADER := preload("res://plush.gdshader")
const ALBEDO := preload("res://plush/godot_plush_albedo.png")
const NORMAL := preload("res://plush/godot_plush_normal.png")
## The run clip is one stride cycle; this is the ground speed it matches at normal playback.
const CLIP_SPEED := 2.2

@onready var skeleton: Skeleton3D = $Model/Rig/Skeleton3D
@onready var mesh: MeshInstance3D = $Model/Rig/Skeleton3D/GodotPlushMesh
@onready var player: AnimationPlayer = $Model/AnimationPlayer

## The material that holds the colours, the eyes and the overalls.
var tint := ShaderMaterial.new()
var motion := PlushMotion.new()
## The bat is attached to the hand bone, so the arm that swings it carries it.
var grip := BoneAttachment3D.new()
var bat: Node3D
var goggles: Node3D


func _ready() -> void:
	_store_rest_positions()
	tint.shader = SHADER
	tint.set_shader_parameter(&"albedo_texture", ALBEDO)
	tint.set_shader_parameter(&"normal_texture", NORMAL)
	mesh.material_override = tint
	motion.material = tint
	skeleton.add_child(motion)
	motion.process_mode = Node.PROCESS_MODE_ALWAYS
	grip.bone_name = &"DEF-hand.R"
	skeleton.add_child(grip)
	bat = Gear.make_bat()
	grip.add_child(bat)
	goggles = Gear.make_goggles()
	add_child(goggles)
	motion.follow_head(goggles)
	player.get_animation(&"run").loop_mode = Animation.LOOP_LINEAR
	player.get_animation(&"idle").loop_mode = Animation.LOOP_LINEAR
	stand()


## Keep each vertex's place in the rest pose in its colour, so the shader can paint the overalls on the
## body whatever the arms are doing. Colours hold 0 to 1: x from -1 to 1, y from 0 to 1.4, z from -0.5 to 0.5.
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


## Run at this ground speed: the clip plays faster or slower so the feet keep up.
func run_at(speed: float) -> void:
	if player.current_animation != &"run":
		player.play(&"run")
	player.speed_scale = speed / CLIP_SPEED
