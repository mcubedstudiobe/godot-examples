class_name Plush
extends Node3D
## One Godot Plush Character (Tibo, MIT). Its own clips are blended in an AnimationTree: idle and run by speed, up and fall by
## vertical speed, and the air against the ground by whether the feet are down. PlushMotion adds breathing, blinking and the
## hands on top, and the ringmaster's coat is painted on it by the shader.

const SHADER := preload("res://plush.gdshader")
const ALBEDO := preload("res://plush/godot_plush_albedo.png")
const NORMAL := preload("res://plush/godot_plush_normal.png")
const RUN_SPEED := 3.2
const AIR_BLEND_RATE := 16.0
## Where the mouth sits on the head bone's side of the plush (the plush's own space), in metres.
const MOUTH_AT := Vector3(0.0, 0.64, 0.415)

@onready var skeleton: Skeleton3D = $Model/Rig/Skeleton3D
@onready var mesh: MeshInstance3D = $Model/Rig/Skeleton3D/GodotPlushMesh
@onready var player: AnimationPlayer = $Model/AnimationPlayer

## The material that holds the colours, the eyes and the coat.
var tint := ShaderMaterial.new()
var motion := PlushMotion.new()
var tree := AnimationTree.new()
var run_blend := 0.0
var air_blend := 0.0
var fall_blend := 0.0
var last_jumps := 0
var mouth_node := Node3D.new()
var mouth_hole := MeshInstance3D.new()
var mouth_teeth := MeshInstance3D.new()
## The mouth's width, how far it is open and how much of the teeth show, each 0 to 1.
var mouth_now := Vector3.ZERO


func _ready() -> void:
	_store_rest_positions()
	tint.shader = SHADER
	tint.set_shader_parameter(&"albedo_texture", ALBEDO)
	tint.set_shader_parameter(&"normal_texture", NORMAL)
	tint.set_shader_parameter(&"outfit", 1)
	mesh.material_override = tint
	motion.material = tint
	skeleton.add_child(motion)
	# The skeleton keeps breathing and blinking while the rest of the scene is held.
	motion.process_mode = Node.PROCESS_MODE_ALWAYS
	_build_tree()
	_make_mouth()


## Keep each vertex's place in the rest pose in its colour, so the shader can paint the coat on the body whatever the arms are
## doing. Colours hold 0 to 1: x from -1 to 1, y from 0 to 1.4, z from -0.5 to 0.5.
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


## Blend the plush's clips: idle to run by speed, up to fall by vertical speed, ground to air.
func _build_tree() -> void:
	for clip: StringName in [&"idle", &"run", &"fall"]:
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	player.get_animation(&"up").loop_mode = Animation.LOOP_NONE
	var root := AnimationNodeBlendTree.new()
	for clip: StringName in [&"idle", &"run", &"up", &"fall"]:
		var node := AnimationNodeAnimation.new()
		node.animation = clip
		root.add_node(clip, node)
	root.add_node(&"up_seek", AnimationNodeTimeSeek.new())
	root.add_node(&"ground", AnimationNodeBlend2.new())
	root.add_node(&"air", AnimationNodeBlend2.new())
	root.add_node(&"main", AnimationNodeBlend2.new())
	root.connect_node(&"ground", 0, &"idle")
	root.connect_node(&"ground", 1, &"run")
	root.connect_node(&"up_seek", 0, &"up")
	root.connect_node(&"air", 0, &"up_seek")
	root.connect_node(&"air", 1, &"fall")
	root.connect_node(&"main", 0, &"ground")
	root.connect_node(&"main", 1, &"air")
	root.connect_node(&"output", 0, &"main")
	tree.tree_root = root
	$Model.add_child(tree)
	tree.anim_player = tree.get_path_to(player)
	tree.active = true


## Feed the tree from the body's motion; called once per physics tick.
func drive(on_floor: bool, speed: float, vy: float, jumps: int, delta: float) -> void:
	run_blend = move_toward(run_blend, clampf(absf(speed) / RUN_SPEED, 0.0, 1.0), delta * 14.0)
	air_blend = move_toward(air_blend, 0.0 if on_floor else 1.0, delta * AIR_BLEND_RATE)
	fall_blend = move_toward(fall_blend, clampf(0.5 - vy / 5.0, 0.0, 1.0), delta * 10.0)
	tree.set(&"parameters/ground/blend_amount", run_blend)
	tree.set(&"parameters/air/blend_amount", fall_blend)
	tree.set(&"parameters/main/blend_amount", air_blend)
	if jumps != last_jumps:
		last_jumps = jumps
		tree.set(&"parameters/up_seek/seek_request", 0.0)


## Keep the plush moving while the game is held: the clips, the breathing and the blinking.
func keep_alive(on: bool) -> void:
	var mode := Node.PROCESS_MODE_ALWAYS if on else Node.PROCESS_MODE_INHERIT
	skeleton.process_mode = mode
	tree.process_mode = mode


func _make_mouth() -> void:
	add_child(mouth_node)
	mouth_node.position = MOUTH_AT
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("#2a0d1c")
	dark.roughness = 0.9
	var white := StandardMaterial3D.new()
	white.albedo_color = Color("#fff8ea")
	white.roughness = 0.6
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 40
	sphere.rings = 20
	mouth_hole.mesh = sphere
	mouth_hole.material_override = dark
	mouth_node.add_child(mouth_hole)
	mouth_teeth.mesh = sphere
	mouth_teeth.material_override = white
	mouth_node.add_child(mouth_teeth)
	motion.follow(&"DEF-head", mouth_node)
	mouth_node.visible = false


## The Godot plush's mouth is a line on its fabric, so an open smile is a small dark oval laid on top of it.
func update_mouth() -> void:
	var open := mouth_now.y
	mouth_node.visible = mouth_now.x > 0.01 and open > 0.012
	mouth_hole.scale = Vector3(mouth_now.x, open, 0.02)
	mouth_teeth.scale = Vector3(mouth_now.x * 0.86, open * 0.46 * mouth_now.z, 0.022)
	mouth_teeth.position = Vector3(0.0, open * 0.34, 0.004)
