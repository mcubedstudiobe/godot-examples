class_name Plush
extends Node3D
## One Godot Plush Character (Tibo, MIT). The clips give it its feet; PlushMotion adds the breathing, the blinking,
## the eyes, the head and the arms on top. Boss and Knight extend this and add what each one wears and holds.

const SHADER := preload("res://plush.gdshader")
const ALBEDO := preload("res://plush/godot_plush_albedo.png")
const NORMAL := preload("res://plush/godot_plush_normal.png")

@onready var skeleton: Skeleton3D = $Model/Rig/Skeleton3D
@onready var mesh: MeshInstance3D = $Model/Rig/Skeleton3D/GodotPlushMesh
@onready var player: AnimationPlayer = $Model/AnimationPlayer

## The material that holds the colours, the eyes and the outfit. `outfit` is 0 for the boss, 1 for the knight (see
## plush.gdshader).
var tint := ShaderMaterial.new()
var motion: PlushMotion
## What the right and the left hand hold: each sits on a BoneAttachment3D on the hand bone, so the arm that swings it
## carries it.
var mount_r: BoneAttachment3D
var mount_l: BoneAttachment3D
var outfit := 0
var body_colour := Color.WHITE
## How far the fabric is repainted in `body_colour`: 0 keeps the plush's own blue.
var recolour := 0.0
## The idle clip's own length in seconds, and the speed it plays at: the number of times it loops each second is
## `idle_speed / IDLE_LENGTH`.
const IDLE_LENGTH := 1.3333334
var idle_speed := 1.0:
	set(value):
		idle_speed = value
		if player != null:
			player.speed_scale = value
		if motion != null:
			motion.rate = value


func _ready() -> void:
	_store_rest_positions()
	tint.shader = SHADER
	tint.set_shader_parameter(&"albedo_texture", ALBEDO)
	tint.set_shader_parameter(&"normal_texture", NORMAL)
	tint.set_shader_parameter(&"outfit", outfit)
	tint.set_shader_parameter(&"body_colour", body_colour)
	tint.set_shader_parameter(&"recolour", recolour)
	mesh.material_override = tint
	motion = PlushMotion.new()
	motion.material = tint
	skeleton.add_child(motion)
	motion.process_mode = Node.PROCESS_MODE_ALWAYS
	mount_l = BoneAttachment3D.new()
	mount_r = BoneAttachment3D.new()
	mount_l.bone_name = &"DEF-hand.L"
	mount_r.bone_name = &"DEF-hand.R"
	skeleton.add_child(mount_l)
	skeleton.add_child(mount_r)
	player.get_animation(&"idle").loop_mode = Animation.LOOP_LINEAR
	player.get_animation(&"walk").loop_mode = Animation.LOOP_LINEAR
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	play_idle()
	_dress()


## What this plush wears and holds: the subclasses fill it in.
func _dress() -> void:
	pass


## Keep each vertex's place in the rest pose in its colour, so the shader can paint the outfit on the body
## whatever the arms are doing. Colours hold 0 to 1: x from -1 to 1, y from 0 to 1.4, z from -0.5 to 0.5.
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


## The idle clip, looping at the plush's own speed.
func play_idle() -> void:
	if player.current_animation != &"idle":
		player.play(&"idle")
	player.speed_scale = idle_speed


## The walk clip at this speed: the feet keep up with the ground the plush covers.
func play_walk(speed: float) -> void:
	if player.current_animation != &"walk":
		player.play(&"walk")
	player.speed_scale = speed
