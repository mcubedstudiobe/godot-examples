class_name Plush
extends Node3D
## One Godot Plush Character (Tibo, MIT). Its own clips give it its feet: idle, walk and run are blended by speed in an
## AnimationTree. PlushMotion adds the breathing, the blinking, the head and the hands on top, and the outfits are painted on it
## by the shader.

const SHADER := preload("res://plush.gdshader")
const ALBEDO := preload("res://plush/godot_plush_albedo.png")
const NORMAL := preload("res://plush/godot_plush_normal.png")
## The speeds where the walk and the run clips are at their natural pace, in metres a second, for a plush at scale 1.
const WALK_PACE := 1.5
const RUN_PACE := 2.9

@onready var skeleton: Skeleton3D = $Model/Rig/Skeleton3D
@onready var mesh: MeshInstance3D = $Model/Rig/Skeleton3D/GodotPlushMesh
@onready var player: AnimationPlayer = $Model/AnimationPlayer

## The material that holds the colours, the eyes and the outfit.
var tint := ShaderMaterial.new()
var motion := PlushMotion.new()
var tree := AnimationTree.new()
## What the right and the left hand hold: each sits on a BoneAttachment3D on the hand bone, so the arm that moves it carries it.
var mount_r := BoneAttachment3D.new()
var mount_l := BoneAttachment3D.new()
var outfit := 1
var accent := Color.WHITE
var body_colour := Color.WHITE
var recolour := 0.0
var pace := 0.0


func _ready() -> void:
	_store_rest_positions()
	tint.shader = SHADER
	tint.set_shader_parameter(&"albedo_texture", ALBEDO)
	tint.set_shader_parameter(&"normal_texture", NORMAL)
	tint.set_shader_parameter(&"outfit", outfit)
	tint.set_shader_parameter(&"accent", accent)
	tint.set_shader_parameter(&"body_colour", body_colour)
	tint.set_shader_parameter(&"recolour", recolour)
	mesh.material_override = tint
	motion.material = tint
	skeleton.add_child(motion)
	# The skeleton keeps breathing and blinking while the rest of the scene is held.
	motion.process_mode = Node.PROCESS_MODE_ALWAYS
	mount_l.bone_name = &"DEF-hand.L"
	mount_r.bone_name = &"DEF-hand.R"
	skeleton.add_child(mount_l)
	skeleton.add_child(mount_r)
	_build_tree()


## Keep each vertex's place in the rest pose in its colour, so the shader can paint the outfit on the body whatever the arms are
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


## Blend the plush's clips by speed: idle, walk and run on one line, then a time scale so the feet keep up with the ground.
func _build_tree() -> void:
	for clip: StringName in [&"idle", &"walk", &"run"]:
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	var root := AnimationNodeBlendTree.new()
	var space := AnimationNodeBlendSpace1D.new()
	space.min_space = 0.0
	space.max_space = 2.0
	space.sync = true
	for point in [[&"idle", 0.0], [&"walk", 1.0], [&"run", 2.0]]:
		var node := AnimationNodeAnimation.new()
		node.animation = point[0]
		space.add_blend_point(node, point[1], -1, point[0])
	root.add_node(&"speed", space)
	root.add_node(&"pace", AnimationNodeTimeScale.new())
	root.connect_node(&"pace", 0, &"speed")
	root.connect_node(&"output", 0, &"pace")
	tree.tree_root = root
	$Model.add_child(tree)
	tree.anim_player = tree.get_path_to(player)
	tree.active = true


## Feed the tree from the body's speed over the ground (metres a second, in the world); called once per physics tick.
func drive(speed: float, world_scale: float) -> void:
	var walk := WALK_PACE * world_scale
	var run := RUN_PACE * world_scale
	var blend := 0.0
	var rate := 1.0
	if speed > 0.15:
		blend = clampf(speed / walk, 0.0, 1.0) if speed < walk else 1.0 + clampf((speed - walk) / (run - walk), 0.0, 1.0)
		rate = speed / (walk if speed < walk else lerpf(walk, run, clampf((speed - walk) / (run - walk), 0.0, 1.0)))
		rate = clampf(rate, 0.6, 1.5)
	tree.set(&"parameters/speed/blend_position", blend)
	tree.set(&"parameters/pace/scale", rate)


## Turn the plush toward `heading` (a world direction), part of the way toward the camera so the face still reads from above. The
## look only reads the camera; nothing in the chase does.
func face(heading: Vector3, delta: float, camera_bias := 0.4, rate := 12.0) -> void:
	var camera := get_viewport().get_camera_3d()
	var toward := Vector3(0.0, 0.0, 1.0)
	if camera != null:
		toward = camera.global_position - global_position
	var want := atan2(heading.x, heading.z)
	if camera_bias > 0.0:
		want = lerp_angle(want, atan2(toward.x, toward.z), camera_bias)
	rotation.y = lerp_angle(rotation.y, want, 1.0 - exp(-rate * delta))


## Keep the plush moving while the game is held: the clips, the breathing and the blinking.
func keep_alive(on: bool) -> void:
	var mode := Node.PROCESS_MODE_ALWAYS if on else Node.PROCESS_MODE_INHERIT
	skeleton.process_mode = mode
	tree.process_mode = mode
