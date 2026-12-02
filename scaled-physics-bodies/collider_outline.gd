class_name ColliderOutline
extends Node3D
## A scripted stand-in for the engine's own collision outlines. `SceneTree.debug_collisions_hint` cannot be switched on while the game runs, and the
## outlines it draws pass through the body's scale, so on a scaled body they would show a squashed outline that is not the collider Jolt uses.
## This draws the collider itself: a wire made from the shape's own debug lines (`Shape3D.get_debug_mesh()`), each line as a thin tube so it
## reads at phone size. For a sphere on a scaled body the wire is the sphere's radius times the average of the body's three scale axes,
## which is what Jolt turns that body's scale into.
##
## The outline is a sibling of the body, never a child: a child of a scaled body would be scaled with it. It follows the body's position and
## turn and ignores its scale.

const THICKNESS := 0.011
const COLOUR := Color(0.2, 1.0, 0.82)
## How long the outline takes to fade in or out, in seconds.
const FADE_SECONDS := 0.3

var body: Node3D
var strength := 0.0
var wanted := false
var multi := MultiMeshInstance3D.new()
## A small label above the outline that says what it is, shown the first time the outline appears.
var tag := Label3D.new()
var tagged := false
var material := StandardMaterial3D.new()
## The radius or the largest distance of the wire from the centre, for the log.
var reach := 0.0


func _ready() -> void:
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = COLOUR
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test = true
	material.render_priority = 20
	material.disable_receive_shadows = true
	multi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multi.material_override = material
	add_child(multi)
	tag.text = "collider"
	tag.font = preload("res://fonts/LilitaOne-Regular.ttf")
	tag.font_size = 40
	tag.pixel_size = 0.0042
	tag.outline_size = 14
	tag.modulate = COLOUR
	tag.outline_modulate = Color(0.04, 0.12, 0.12)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.fixed_size = false
	tag.render_priority = 21
	tag.top_level = true
	tag.visible = false
	add_child(tag)
	visible = false


## Draw `shape` around `body`. `factor` stretches the wire from the shape's centre: for a sphere on a scaled body it is the average of the scale axes.
## `offset` is where the shape sits in the body.
func build(target: Node3D, shape: Shape3D, factor := 1.0, offset := Vector3.ZERO) -> void:
	body = target
	var lines := _lines(shape)
	var tube := CylinderMesh.new()
	tube.top_radius = THICKNESS
	tube.bottom_radius = THICKNESS
	tube.height = 1.0
	tube.radial_segments = 6
	tube.rings = 1
	tube.cap_top = false
	tube.cap_bottom = false
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = tube
	instances.instance_count = lines.size() / 2
	reach = 0.0
	for i in lines.size() / 2:
		var a := lines[i * 2] * factor + offset
		var b := lines[i * 2 + 1] * factor + offset
		reach = maxf(reach, maxf(a.length(), b.length()))
		var along := b - a
		var up := along.normalized()
		var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
		var basis := Basis(side, up * along.length(), side.cross(up))
		instances.set_instance_transform(i, Transform3D(basis, (a + b) * 0.5))
	multi.multimesh = instances


func _lines(shape: Shape3D) -> PackedVector3Array:
	var mesh := shape.get_debug_mesh()
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: Variant = arrays[Mesh.ARRAY_INDEX]
	if indices == null or (indices as PackedInt32Array).is_empty():
		return vertices
	var lines := PackedVector3Array()
	for i: int in (indices as PackedInt32Array):
		lines.append(vertices[i])
	return lines


func show_outline(on: bool) -> void:
	wanted = on


## Name the outline with the small label while it is shown.
func label(on: bool) -> void:
	tagged = on


func _process(delta: float) -> void:
	strength = move_toward(strength, 1.0 if wanted else 0.0, delta / FADE_SECONDS)
	visible = strength > 0.0 and is_instance_valid(body)
	if not visible:
		return
	material.albedo_color = Color(COLOUR.r, COLOUR.g, COLOUR.b, strength)
	tag.visible = tagged
	tag.modulate = Color(COLOUR.r, COLOUR.g, COLOUR.b, strength)
	tag.outline_modulate = Color(0.04, 0.12, 0.12, strength)
	tag.global_position = body.global_position + Vector3(0.0, reach + 0.35, 0.0)
	global_transform = Transform3D(body.global_basis.orthonormalized(), body.global_position)
