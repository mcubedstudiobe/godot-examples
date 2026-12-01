class_name Plush
extends Node3D
## One Godot Plush Character (Tibo, MIT). The clips give it its feet; PlushMotion adds the breathing, the blinking, the
## eyes, the head and the arms on top. Caster and Trainee extend this and add what each one wears and does.

const SHADER := preload("res://plush.gdshader")
const ALBEDO := preload("res://plush/godot_plush_albedo.png")
const NORMAL := preload("res://plush/godot_plush_normal.png")
## Where the mouth sits on the head bone's side of the plush (the plush's own space), in metres.
const MOUTH_AT := Vector3(0.0, 0.64, 0.415)
## The render layer only the caster's own light reaches (layer 1 is everything else).
const LAYER_CASTER := 2
## The render layer only the trainees' own soft light reaches, so they stay readable in the dark while the moor does not.
const LAYER_TRAINEE := 3

@onready var skeleton: Skeleton3D = $Model/Rig/Skeleton3D
@onready var mesh: MeshInstance3D = $Model/Rig/Skeleton3D/GodotPlushMesh
@onready var player: AnimationPlayer = $Model/AnimationPlayer

## The material that holds the colours, the eyes and the outfit.
var tint := ShaderMaterial.new()
var motion: PlushMotion
## A BoneAttachment3D on each hand bone: whatever the paw holds is a child of it, so it goes wherever the hand goes.
var paw_l: BoneAttachment3D
var paw_r: BoneAttachment3D
var mouth_node := Node3D.new()
var mouth_hole := MeshInstance3D.new()
var mouth_teeth := MeshInstance3D.new()
var mouth_tongue := MeshInstance3D.new()
## The mouth's width, how far it is open and how much of the teeth show, each 0 to 1.
var mouth_now := Vector3.ZERO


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
	_make_mouth()
	_dress()


## What this plush wears: the subclass fills it in.
func _dress() -> void:
	pass


## Keep each vertex's place in the rest pose in its colour, so the shader can paint the outfit on the body whatever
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


## Put this plush, and everything it wears and holds, on a render layer too.
func add_to_layer(layer: int) -> void:
	_layer_walk(self, layer)


func _layer_walk(node: Node, layer: int) -> void:
	var visual := node as VisualInstance3D
	if visual != null:
		visual.set_layer_mask_value(layer, true)
	for child in node.get_children():
		_layer_walk(child, layer)


func _make_mouth() -> void:
	add_child(mouth_node)
	mouth_node.position = MOUTH_AT
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("#2a0d1c")
	dark.roughness = 0.9
	var white := StandardMaterial3D.new()
	white.albedo_color = Color("#fff8ea")
	white.roughness = 0.6
	var pink := StandardMaterial3D.new()
	pink.albedo_color = Color("#ff6f8f")
	pink.roughness = 0.8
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
	mouth_tongue.mesh = sphere
	mouth_tongue.material_override = pink
	mouth_node.add_child(mouth_tongue)
	motion.follow(&"DEF-head", mouth_node)
	mouth_node.visible = false


## The Godot plush's mouth is a line on its fabric, so a gritted or open mouth is a small dark oval laid on top of it.
func update_mouth() -> void:
	var open := mouth_now.y
	mouth_node.visible = mouth_now.x > 0.01 and open > 0.012
	mouth_hole.scale = Vector3(mouth_now.x, open, 0.02)
	mouth_teeth.scale = Vector3(mouth_now.x * 0.86, open * 0.46 * mouth_now.z, 0.022)
	mouth_teeth.position = Vector3(0.0, open * 0.34, 0.004)
	var tongue := 1.0 - mouth_now.z
	mouth_tongue.scale = Vector3(mouth_now.x * 0.6, open * 0.45, 0.022) * tongue
	mouth_tongue.position = Vector3(0.0, -open * 0.4, 0.004)
